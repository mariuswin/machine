# Schemium's desktop inside another one, on a machine with Nix (not Guix):
# River runs as a window, Gliver arranges the windows in it, Hubert and page
# open in it, with the machine's configuration (config/, my/settings.scm).
#
#   nix run .#nested            # from a checkout of this repository
#   nix run .#iso               # build the installation image (iso/)
#   nix run .#demo              # record the films and pictures (demo/)
#
# The machine itself is built by Guix (system.scm, home.scm); this flake
# is only for trying the session elsewhere. Gliver is the same commit as
# in my/packages.scm.
{
  description = "Schemium's Gliver session nested in another Wayland desktop";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  # For G-Golf and the libraries page runs with (its dev shell's), and page
  # itself when there is no checkout of it. flake.lock should name the commit
  # of my/packages.scm:
  #   nix flake lock --override-input page github:mariuswin/page/COMMIT
  inputs.page.url = "github:mariuswin/page";

  outputs = { self, nixpkgs, page }:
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

        # `page` from the checkout in PAGE_DIR (default ~/Sync/Code/page),
        # with what page's dev shell sets, so it starts without
        # `nix develop`. Its nixpkgs is page's own, which G-Golf is built
        # against.
        page-run =
          let
            system = pkgs.stdenv.hostPlatform.system;
            pp = page.inputs.nixpkgs.legacyPackages.${system};
            g-golf = page.packages.${system}.g-golf;
          in pkgs.writeShellScriptBin "page" ''
            dir="''${PAGE_DIR:-$HOME/Sync/Code/page}"
            export PATH="${pp.guile}/bin:$PATH"
            export GUILE_LOAD_PATH="$dir:${g-golf}/share/g-golf:${pp.guile-lib}/share/guile/site/3.0''${GUILE_LOAD_PATH:+:$GUILE_LOAD_PATH}"
            export GUILE_LOAD_COMPILED_PATH="${g-golf}/lib/g-golf/guile/3.0/site-ccache:${pp.guile-lib}/lib/guile/3.0/site-ccache''${GUILE_LOAD_COMPILED_PATH:+:$GUILE_LOAD_COMPILED_PATH}"
            export GI_TYPELIB_PATH="${pp.lib.makeSearchPath "lib/girepository-1.0" [ pp.gtk4 pp.webkitgtk_6_0 pp.glib.out pp.gobject-introspection pp.pango.out pp.gdk-pixbuf pp.harfbuzz pp.graphene pp.libsoup_3 pp.cairo ]}"
            export GIO_EXTRA_MODULES="${pp.glib-networking}/lib/gio/modules"
            export XDG_DATA_DIRS="${pp.gtk4}/share/gsettings-schemas/${pp.gtk4.name}:${pp.gsettings-desktop-schemas}/share/gsettings-schemas/${pp.gsettings-desktop-schemas.name}''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
            exec "$dir/bin/page" "$@"
          '';

        # The fonts home.scm installs, on top of the desktop's own.
        fonts-conf = pkgs.writeText "fonts.conf" ''
          <?xml version="1.0"?>
          <!DOCTYPE fontconfig SYSTEM "fonts.dtd">
          <fontconfig>
            <include ignore_missing="yes">/etc/fonts/fonts.conf</include>
          ${pkgs.lib.concatMapStrings (f: "  <dir>${f}/share/fonts</dir>\n") (with pkgs; [
            libertinus cascadia-code newcomputermodern iosevka-bin dejavu_fonts
          ])}</fontconfig>
        '';

        nested = pkgs.writeShellApplication {
          name = "schemium-nested";
          # What home.scm puts on the machine for the session: foot,
          # xdg-open, passage (page fills logins from it), wl-clipboard.
          runtimeInputs = [
            gliver page-run pkgs.river pkgs.foot pkgs.guile pkgs.xdg-utils
            pkgs.passage pkgs.age pkgs.wl-clipboard pkgs.procps pkgs.nix
          ];
          text = builtins.readFile ./tools/nested.sh;
          runtimeEnv = {
            # Seen by the script as the repository when no checkout is given.
            SCHEMIUM_STORE = "${self}";
            SCHEMIUM_FONTS_CONF = "${fonts-conf}";
            # page's files when there is no checkout of it.
            PAGE_STORE = "${page}";
          };
        };

        # What demo/keyboard.py needs: a US keymap and the protocols as
        # Python modules.
        demo-keyboard = pkgs.runCommand "demo-keyboard" {
          nativeBuildInputs = [ (pkgs.python3.withPackages (p: [ p.pywayland ])) pkgs.libxkbcommon pkgs.pkg-config pkgs.wayland-scanner ];
        } ''
          mkdir -p $out/proto
          python3 -m pywayland.scanner -o $out/proto \
            -i ${pkgs.wayland-scanner}/share/wayland/wayland.xml \
               ${pkgs.wtype.src}/protocol/virtual-keyboard-unstable-v1.xml
          XKB_CONFIG_ROOT=${pkgs.xkeyboard_config}/share/X11/xkb \
            xkbcli compile-keymap --layout us > $out/us.xkb
        '';

        # `nix run .#demo`: the films and pictures (demo/README.md). Runs the
        # script of the checkout it is started in.
        demo = pkgs.writeShellApplication {
          name = "schemium-demo";
          runtimeInputs = with pkgs; [
            sway wf-recorder grim ffmpeg gifski imagemagick bubblewrap dbus git
            guile procps gnutar foot nix (python3.withPackages (p: [ p.pywayland ]))
          ];
          runtimeEnv = {
            DEMO_NESTED = "${nested}/bin/schemium-nested";
            DEMO_PAGE = "${page-run}/bin/page";
            DEMO_FONTS = "${fonts-conf}";
            DEMO_KEYBOARD = "${demo-keyboard}";
          };
          text = ''
            [ -f demo/record.sh ] || { echo "start it in a checkout of schemium" >&2; exit 1; }
            exec bash demo/record.sh "$@"
          '';
        };

        # `nix run .#iso`: the installation image (tools/iso.sh, installer.scm).
        iso = pkgs.writeShellApplication {
          name = "schemium-iso";
          runtimeInputs = with pkgs; [ guix bubblewrap git gnutar gnugrep gnused coreutils findutils bash cacert ];
          runtimeEnv = {
            GUIX_KEYS = "${pkgs.guix}/share/guix";
            CERTS = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
          };
          text = ''
            [ -f tools/iso.sh ] || { echo "start it in a checkout of schemium" >&2; exit 1; }
            exec bash tools/iso.sh "$@"
          '';
        };

        default = nested;
      });

      apps = forAll (pkgs: {
        nested = {
          type = "app";
          program = "${self.packages.${pkgs.system}.nested}/bin/schemium-nested";
        };
        demo = {
          type = "app";
          program = "${self.packages.${pkgs.system}.demo}/bin/schemium-demo";
        };
        iso = {
          type = "app";
          program = "${self.packages.${pkgs.system}.iso}/bin/schemium-iso";
        };
        default = self.apps.${pkgs.system}.nested;
      });
    };
}
