# Runs the services that hosts add for themselves in a virtual machine, with stand-ins
# for the hardware and the model. Run it with `nix build .#services-test`; needs KVM.
{
  lib,
  linkFarmFromDrvs,
  testers,
  writers,
  writeShellScriptBin,
  localLlm,
}:
let
  # Loads for a few seconds, as the real server does, and then answers.
  model = writers.writePython3 "stand-in-model" { } ''
    import time
    from http.server import BaseHTTPRequestHandler, HTTPServer

    started = time.time()


    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            self.send_response(200 if time.time() - started > 3 else 503)
            self.end_headers()
            self.wfile.write(b"an answer")


    HTTPServer(("127.0.0.1", 8083), Handler).serve_forever()
  '';

  # Stand-ins for the PCI tools. The card is on the bus when /run/card exists, and it
  # comes back after as many retrains as /run/retrains-needed says.
  lspci = writeShellScriptBin "lspci" ''
    if [ -e /run/card ]; then echo "03:00.0 0300: 1002:7551"; fi
  '';
  setpci = writeShellScriptBin "setpci" ''
    echo "$@" >> /run/retrains
    if [ "$(wc -l < /run/retrains)" -ge "$(cat /run/retrains-needed)" ]; then touch /run/card; fi
  '';
in
linkFarmFromDrvs "launcher-os-service-tests" [
  (testers.runNixOSTest {
    name = "launcher-os-local-llm";
    nodes.machine = _: {
      imports = [ localLlm ];
      launcher-os.localLlm.enable = true;
      systemd.user.services.local-llm-server.serviceConfig.ExecStart = lib.mkForce "${model}";
      users.users.alice = {
        isNormalUser = true;
        uid = 1000;
        linger = true;
      };
    };
    testScript = ''
      def user(command):
          return f"systemctl --user --machine=alice@.host {command}"

      machine.wait_for_unit("multi-user.target")
      machine.wait_until_succeeds(user("is-active local-llm.socket"))

      with subtest("nothing runs before the first request"):
          machine.fail(user("is-active local-llm-server.service"))

      with subtest("the first request starts the server and is answered"):
          assert machine.succeed("curl -sf --max-time 60 http://127.0.0.1:8082/") == "an answer"
          machine.succeed(user("is-active local-llm-server.service"))
          assert machine.succeed("curl -sf --max-time 5 'http://[::1]:8082/'") == "an answer"

      with subtest("the server stops with the proxy, and the next request starts it again"):
          machine.succeed(user("stop local-llm.service"))
          machine.wait_until_fails(user("is-active local-llm-server.service"))
          assert machine.succeed("curl -sf --max-time 60 http://127.0.0.1:8082/") == "an answer"
    '';
  })
  (testers.runNixOSTest {
    name = "launcher-os-madxp";
    nodes.machine =
      { pkgs, ... }:
      {
        imports = [
          ../hosts/madxp/diagnostics.nix
          ../hosts/madxp/gpu-recovery.nix
        ];
        users.users = {
          root.password = "root";
          alice = {
            isNormalUser = true;
            password = "alice";
          };
        };
        systemd.tmpfiles.rules = [ "f /run/retrains-needed - - - - 2" ];
        systemd.services.gpu-pcie-recover.path = lib.mkBefore [
          lspci
          setpci
        ];
        # In place of the greeter: notes whether the card was there when it started.
        systemd.services.greetd = {
          wantedBy = [ "multi-user.target" ];
          script = "touch /run/greeter-started; test -e /run/card && touch /run/greeter-saw-card";
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };
        };
        environment.systemPackages = [
          pkgs.sshpass
        ];
      };
    testScript = ''
      machine.wait_for_unit("multi-user.target")

      with subtest("a card that is missing at boot is back before the greeter starts"):
          machine.succeed("test -e /run/greeter-saw-card")
          assert machine.succeed("cat /run/retrains").splitlines() == [
              "-s 0000:00:01.0 CAP_EXP+0x10.w=0x20:0x20"
          ] * 2

      with subtest("a card that is present is left alone"):
          machine.succeed("rm /run/retrains", "systemctl restart gpu-pcie-recover")
          machine.fail("test -e /run/retrains")

      with subtest("after three attempts it gives up, and the greeter still starts"):
          machine.succeed("rm /run/card /run/greeter-started", "echo 9 > /run/retrains-needed")
          machine.succeed("systemctl stop greetd gpu-pcie-recover")
          machine.execute("systemctl start greetd")
          assert machine.succeed("wc -l < /run/retrains").strip() == "3"
          machine.succeed("systemctl is-failed gpu-pcie-recover")
          machine.succeed("test -e /run/greeter-started")

      with subtest("with the card gone, the owner can log in over SSH and root cannot"):
          ssh = "sshpass -p {0} ssh -o StrictHostKeyChecking=no {0}@localhost id -un"
          machine.wait_for_unit("sshd.service")
          assert machine.succeed(ssh.format("alice")).strip() == "alice"
          machine.fail(ssh.format("root"))

      with subtest("every SysRq key works"):
          assert machine.succeed("cat /proc/sys/kernel/sysrq").strip() == "1"
    '';
  })
]
