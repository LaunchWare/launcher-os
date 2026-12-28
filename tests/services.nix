# Runs the services that hosts add for themselves in a virtual machine, with stand-ins
# for the hardware and the model. Run it with `nix build .#services-test`; needs KVM.
{
  lib,
  linkFarmFromDrvs,
  testers,
  writers,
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
]
