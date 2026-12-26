# lavish-axi (https://github.com/kunchenguid/lavish-axi), built from the
# prebuilt npm release. Only runtime dependencies are installed, pinned by the
# vendored package-lock.json.
#
# To update: bump version, regenerate package-lock.json from the new release's
# package.json with devDependencies and scripts removed, and refresh both hashes.
{ lib, buildNpmPackage, fetchurl, jq, nodejs }:

buildNpmPackage rec {
  pname = "lavish-axi";
  version = "0.1.104";

  src = fetchurl {
    url = "https://registry.npmjs.org/lavish-axi/-/lavish-axi-${version}.tgz";
    hash = "sha256-MYvWaArLG0xJ/VYr5lZLZW1YjnAJaRYbvC6GYnMUS9U=";
  };
  sourceRoot = "package";

  npmDepsHash = "sha256-13YZ6HAjRtjMzd5Q2xEmS5mrLsHwuXRpPm1aWicSLnU=";

  inherit nodejs;

  # The release already contains the built dist/. Drop dev dependencies and
  # the build scripts so npm only installs what the CLI needs at runtime.
  postPatch = ''
    ${lib.getExe jq} 'del(.devDependencies, .scripts)' package.json > package.json.new
    mv package.json.new package.json
    cp ${./package-lock.json} package-lock.json
  '';

  dontNpmBuild = true;

  meta = {
    description = "Lavish Editor: review and annotate agent-written HTML artifacts";
    homepage = "https://github.com/kunchenguid/lavish-axi";
    license = lib.licenses.mit;
    mainProgram = "lavish-axi";
  };
}
