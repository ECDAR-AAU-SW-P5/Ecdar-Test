# Shell for building the test framework. The protobuf definitions are a submodule:
#
#   git submodule update --init --recursive
#   nix develop -c ./gradlew --no-daemon assemble
{
  description = "Tools to build Ecdar-Test";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { nixpkgs, ... }:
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
      devShells.x86_64-linux.default = pkgs.mkShell {
        packages = [ jdk ];

        # gradlew starts $JAVA_HOME/bin/java.
        JAVA_HOME = fhsJava;
      };
    };
}
