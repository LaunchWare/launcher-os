# Runs the services that hosts add for themselves in a virtual machine, with stand-ins
# for the hardware, the model and the base module. Run it with `nix build .#services-test`;
# needs KVM.
{
  lib,
  linkFarmFromDrvs,
  testers,
  writers,
  writeShellScriptBin,
  dev,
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

  # Stands in for the login screen: logs alice in through greetd once /run/log-in exists.
  greeter = writers.writePython3 "stand-in-greeter" { } ''
    import json
    import os
    import socket
    import struct
    import time

    while not os.path.exists("/run/log-in"):
        time.sleep(0.2)

    greetd = socket.socket(socket.AF_UNIX)
    greetd.connect(os.environ["GREETD_SOCK"])


    def request(**message):
        body = json.dumps(message).encode()
        greetd.sendall(struct.pack("=I", len(body)) + body)
        (length,) = struct.unpack("=I", greetd.recv(4))
        return json.loads(greetd.recv(length))


    reply = request(type="create_session", username="alice")
    while reply["type"] == "auth_message":
        reply = request(type="post_auth_message_response", response="alice")
    assert reply["type"] == "success", reply
    request(type="start_session", cmd=["sleep", "infinity"], env=[])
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

  # Stands in for base.nix, for the two things the dev module needs from it: the
  # option naming the primary user, and unfree packages, since the coding agents
  # in its package list are unfree. Importing base.nix itself would bring the boot
  # loader, networking, audio and the whole command-line toolkit along for a
  # test of a database and four environment variables.
  baseStandIn =
    { lib, ... }:
    {
      options.launcher-os.user = lib.mkOption { type = lib.types.str; };
      config.nixpkgs.config.allowUnfree = true;
    };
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
        password = "alice";
      };
      services.greetd = {
        enable = true;
        settings.default_session.command = "${greeter}";
      };
    };
    testScript = ''
      def user(command):
          return f"systemctl --user --machine=alice@.host {command}"

      machine.wait_for_unit("multi-user.target")

      with subtest("the socket listens for the owner, not for the greeter"):
          uid = machine.succeed("id -u greeter").strip()
          machine.wait_until_succeeds(f"systemctl is-active user@{uid}.service")
          machine.succeed("touch /run/log-in")
          machine.wait_until_succeeds("systemctl is-active user@1000.service")
          # The conflict only exists while both user managers are running.
          machine.succeed(f"systemctl is-active user@{uid}.service")
          machine.succeed(user("is-active local-llm.socket"))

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
    name = "launcher-os-dev";
    # So the node below may set nixpkgs.overlays: runNixOSTest pins node.pkgs,
    # which makes every nixpkgs.* option read-only.
    node.pkgsReadOnly = false;
    nodes.machine =
      { lib, ... }:
      {
        imports = [
          dev
          baseStandIn
        ];
        config = {
          launcher-os = {
            user = "alice";
            dev.enable = true;
          };
          users.users.alice = {
            isNormalUser = true;
            uid = 1000;
          };
          # texlive is 2.27 GB of the dev module's 3.46 GB and has nothing to do
          # with the database. Stubbing the package is the way to keep it out of
          # the image: environment.systemPackages cannot be overridden, because
          # some sixty modules contribute to it -- including the ones that put
          # bash and systemctl on the path, without which the test harness's own
          # root shell never starts.
          nixpkgs.overlays = [ (_: prev: { texliveMedium = prev.emptyDirectory; }) ];
          # The mise runtimes are not under test, and their libraries are another
          # graphics closure.
          programs.nix-ld.enable = lib.mkForce false;
        };
      };
    testScript = ''
      APP = "env PGPASSWORD=qwerty psql -h localhost -U app"

      # postgresql-setup, not postgresql: ensureUsers creates the roles from that
      # unit, which only runs once the server is accepting connections. Waiting on
      # the server alone is a race a warm machine wins and a CI runner loses, and
      # postgres reports a role that does not exist yet as a failed password.
      machine.wait_for_unit("postgresql-setup.service")

      with subtest("the owner is still a superuser over the local socket"):
          # -d, because psql would otherwise look for a database named after the user.
          owner = """su alice -c 'psql -d postgres -tAc "SELECT usesuper FROM pg_user WHERE usename = current_user"'"""
          assert machine.succeed(owner).strip() == "t"

      with subtest("an application connects over TCP with the password"):
          whoami = f"{APP} -d postgres -tAc 'SELECT current_user'"
          assert machine.succeed(whoami).strip() == "app"

      with subtest("the wrong password is refused"):
          machine.fail("env PGPASSWORD=wrong psql -h localhost -U app -d postgres -tAc 'SELECT 1'")

      with subtest("the role creates a database of its own"):
          machine.succeed("env PGPASSWORD=qwerty createdb -h localhost -U app myapp")
          assert machine.succeed(f"{APP} -d myapp -tAc 'SELECT current_database()'").strip() == "myapp"

      with subtest("a login session is told where Prisma's engines are"):
          # -l, because the variables arrive through the login process: pam_env
          # for a graphical session, /etc/set-environment for a shell.
          read = "su -l alice -c 'echo $PRISMA_SCHEMA_ENGINE_BINARY $PRISMA_QUERY_ENGINE_LIBRARY'"
          schema_engine, query_engine = machine.succeed(read).split()

          # Prisma resolves these paths and runs them without checking a version,
          # so what they point at has to be an engine that works.
          assert "schema-engine-cli" in machine.succeed(f"{schema_engine} --version")
          machine.succeed(f"test -f {query_engine}")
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
