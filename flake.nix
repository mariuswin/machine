# Schemium's desktop inside another one, on a machine with Nix (not Guix):
# River runs as a window, Gliver arranges the windows in it, Hubert opens
# in it. Gliver's config is the machine's config/gliver/init.scm.
#
#   nix run .#nested            # from a checkout of this repository
#
# The machine itself is built by Guix (system.scm, home.scm); this flake
# is only for trying the session elsewhere. Gliver is the same commit as
# in my/packages.scm.
{
  description = "Schemium's Gliver session nested in another Wayland desktop";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in {
      packages = forAll (pkgs: rec {
        gliver = pkgs.stdenv.mkDerivation {
          pname = "gliver";
          version = "0.0.6-0.aa65271";
          src = pkgs.fetchFromGitea {
            domain = "codeberg.org";
            owner = "ebeem";
            repo = "gliver";
            rev = "aa652715a9f46a8a716c660f45523e419e5bb512";
            hash = "sha256-tnJzN/ppUTwSjX/8ZiO5Z9+fZG8gx2uav8B84KD7E9I=";
          };
          nativeBuildInputs = with pkgs; [ pkg-config guile makeWrapper ];
          buildInputs = with pkgs; [
            guile guile-cairo librsvg libxkbcommon pango wayland wayland-protocols
          ];
          dontConfigure = true;
          makeFlags = [ "PREFIX=$(out)" ];
          # The programs find their own modules and Guile-Cairo's without
          # anything on the user's load path (nixpkgs' Guile-Cairo has its
          # module in share/guile/site and no compiled files).
          postFixup = ''
            for p in gliver gliver-repl; do
              wrapProgram $out/bin/$p \
                --prefix GUILE_LOAD_PATH : $out/share/guile/site/3.0:${pkgs.guile-cairo}/share/guile/site \
                --prefix GUILE_LOAD_COMPILED_PATH : $out/lib/guile/3.0/site-ccache
            done
          '';
        };

        nested = pkgs.writeShellApplication {
          name = "schemium-nested";
          runtimeInputs = [ gliver pkgs.river pkgs.foot pkgs.procps pkgs.nix ];
          text = builtins.readFile ./tools/nested.sh;
          # Seen by the script as the repository when no checkout is given.
          runtimeEnv.SCHEMIUM_STORE = "${self}";
        };

        default = nested;
      });

      apps = forAll (pkgs: {
        nested = {
          type = "app";
          program = "${self.packages.${pkgs.system}.nested}/bin/schemium-nested";
        };
        default = self.apps.${pkgs.system}.nested;
      });
    };
}
