inputs:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.launcher-os.localLlm;

  # Without the chat page: applications bring their own.
  llama-cpp = inputs.llama-cpp.packages.${pkgs.stdenv.hostPlatform.system}.vulkan.override {
    useWebUi = false;
  };

  models = "%h/models/qwen4-35b-a3b";
  backend = "127.0.0.1:8083";
in
{
  options.launcher-os.localLlm.enable = lib.mkEnableOption "a local language model, started on demand";

  # The socket listens from login. The first connection starts the proxy, which starts
  # the server and forwards to it. When the proxy has been idle long enough it exits
  # and takes the server with it, which frees about 30 GB of video memory.
  config = lib.mkIf cfg.enable {
    systemd.user.sockets.local-llm = {
      description = "Local language model, started on demand";
      wantedBy = [ "sockets.target" ];
      # Not for the greeter, which has a user manager of its own. That one is still
      # running when the owner's starts, and would hold the port.
      unitConfig.ConditionUser = "!@system";
      # Both, because localhost can resolve to either.
      listenStreams = [
        "127.0.0.1:8082"
        "[::1]:8082"
      ];
    };

    systemd.user.services.local-llm = {
      description = "Forwards requests to the local language model";
      requires = [
        "local-llm.socket"
        "local-llm-server.service"
      ];
      after = [
        "local-llm.socket"
        "local-llm-server.service"
      ];
      serviceConfig = {
        ExecStart = "${config.systemd.package}/lib/systemd/systemd-socket-proxyd --exit-idle-time=15min ${backend}";
        # Not StopWhenUnneeded on the server: systemd would stop it as soon as it is
        # up, because the proxy that needs it is still waiting to start.
        ExecStopPost = "-${config.systemd.package}/bin/systemctl --user --no-block stop local-llm-server.service";
        PrivateTmp = true;
      };
    };

    systemd.user.services.local-llm-server = {
      description = "Local language model server (Qwen4 35B)";
      startLimitIntervalSec = 120;
      startLimitBurst = 3;
      serviceConfig = {
        Type = "exec";
        # No --n-gpu-layers: with a fixed number the server gives up when video memory
        # is short. Without one it moves as much to the GPU as fits.
        ExecStart = lib.concatStringsSep " " [
          "${llama-cpp}/bin/llama-server"
          "--model ${models}/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf"
          "--spec-draft-model ${models}/MTP/mtp-Qwen4-35B-A3B-Q4_K.gguf"
          "--spec-type draft-mtp"
          "--host 127.0.0.1 --port 8083"
          "--ctx-size 262144"
          "--flash-attn on"
          "--cache-type-k q8_0 --cache-type-v q8_0"
          "--batch-size 512"
          "--parallel 1"
          # What the model card recommends for thinking mode.
          "--temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.0"
        ];
        # The server answers 503 until the model is loaded, and the proxy must not
        # forward anything before that.
        ExecStartPost = "${lib.getExe pkgs.curl} --silent --fail --output /dev/null --retry 300 --retry-delay 1 --retry-all-errors http://${backend}/health";
        TimeoutStartSec = 300;
        Restart = "on-failure";
        RestartSec = 5;
      };
    };
  };
}
