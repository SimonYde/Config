# Python package set for Gramps Web.
#
# The derivations come from the gramps-web-nix flake, but are instantiated
# against this repository's nixpkgs and Python 3.13.  Gramps and its addons
# are not ready for the Python 3.14 default yet, and the flake still uses the
# pre-25.11 `gexiv2` package name.
{
  pkgs,
  grampsWebSrc,
}:
let
  inherit (pkgs) lib;

  noCheck =
    pkg:
    pkg.overridePythonAttrs (_: {
      doCheck = false;
      doInstallCheck = false;
      # Upstream's derivation is named gramps-web-api while the distribution
      # is gramps_webapi; newer nixpkgs enforces the normalized name.
      dontCheckPythonMetadata = true;
    });

  pkgDir = grampsWebSrc + "/pkgs";

  grampsOverrides = pyfinal: pyprev: {
    gramps = noCheck (
      pyfinal.callPackage (pkgDir + "/gramps") {
        gexiv2 = pkgs.gexiv2_0_10;
      }
    );
    gramps-ql = noCheck (pyfinal.callPackage (pkgDir + "/gramps-ql.nix") { });
    gramps-object-query-language = noCheck (
      pyfinal.callPackage (pkgDir + "/gramps-object-query-language.nix") { }
    );
    # webargs 8.7.1 requires flit_core<4, but nixpkgs now ships flit-core 4.
    webargs = pyprev.webargs.overridePythonAttrs (_: {
      build-system = [ pyfinal.flit-core_3 ];
    });
    gramps-gedcom7 = noCheck (pyfinal.callPackage (pkgDir + "/gramps-gedcom7.nix") { });
    gedcom7 = noCheck (pyfinal.callPackage (pkgDir + "/gedcom7.nix") { });
    yclade = noCheck (pyfinal.callPackage (pkgDir + "/yclade.nix") { });
    flask-smorest = noCheck (
      (pyfinal.callPackage (pkgDir + "/flask-smorest.nix") { }).overridePythonAttrs (_: {
        build-system = [ pyfinal.flit-core_3 ];
      })
    );
    # gramps-web-api >= 3.25 requires Authlib >= 1.9 (OIDC).
    authlib =
      if lib.versionAtLeast pyprev.authlib.version "1.9.0" then
        pyprev.authlib
      else
        noCheck (
          pyprev.authlib.overridePythonAttrs (_: rec {
            version = "1.9.10";
            src = pkgs.fetchPypi {
              pname = "authlib";
              inherit version;
              hash = "sha256-90U8Sj9ZdflMxVIjxNSP+cfY07Tj1yftJUntrrm4XVA=";
            };
          })
        );
    gramps-web-api = noCheck (pyfinal.callPackage (pkgDir + "/gramps-web-api") { });
  };
in
pkgs.python313.override (old: {
  packageOverrides = lib.composeExtensions (old.packageOverrides or (_: _: { })) grampsOverrides;
})
