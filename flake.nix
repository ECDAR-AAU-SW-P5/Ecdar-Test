# Builds the test framework.
#
#   nix run .#build        # the whole build, writes build/libs/Ecdar-test.jar
#   nix develop            # a shell for working on it, with JDK 11 for ./gradlew
#
# The protobuf definitions are a submodule. The build fetches it when it is
# missing. In the shell, that is: git submodule update --init
{
  description = "Tools to build Ecdar-Test";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { self, nixpkgs, ... }:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      jdk = pkgs.jdk11;

      # Gradle downloads protoc and its gRPC plugin as ordinary Linux programs,
      # which need the loader in /lib64 that NixOS lacks. This `java` runs in an
      # environment that has it, and so does everything Gradle starts from there.
      fhsJava = pkgs.buildFHSEnv {
        name = "java";
        targetPkgs = _: [ jdk ];
        runScript = "${jdk}/bin/java";
      };
    in
    {
      # The whole build, for `nix run .#build` from any directory of the repository.
      # Each step runs in the dev shell below, which has the tools.
      packages.x86_64-linux.build = pkgs.writeShellApplication {
        name = "build";
        text = ''
          develop() { nix --extra-experimental-features "nix-command flakes" develop path:${self} --command "$@"; }
          root=$(git rev-parse --show-toplevel)
          cd "$root"

          # Only when it is missing, so a checkout or changes of your own stay as they are.
          if [ ! -e src/main/Ecdar-ProtoBuf/.git ]; then
            echo "== Submodule src/main/Ecdar-ProtoBuf"
            git submodule update --init src/main/Ecdar-ProtoBuf
          fi

          echo "== Test framework"
          develop ./gradlew --no-daemon assemble

          echo "Built $root/build/libs/Ecdar-test.jar"
        '';
      };

      devShells.x86_64-linux.default = pkgs.mkShell {
        packages = [ jdk ];

        # gradlew starts $JAVA_HOME/bin/java.
        JAVA_HOME = fhsJava;
      };
    };
}
