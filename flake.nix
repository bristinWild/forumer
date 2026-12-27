{
  description = "Forumer - Logos ui_qml module (C++ backend + QML view)";

  inputs = {
    # The 0.3 generation: what today's Basecamp loads (0.2 modules don't).
    logos-module-builder.url = "github:logos-co/logos-module-builder/0.3.2";
    # Core module dependency - must match metadata.json "dependencies".
    # v0.4.2 is the current delivery of testnet v0.4. Network: see bootstrap() -
    # logos.dev by default (no RLN), logos.test when chosen in Settings.
    delivery_module.url = "github:logos-co/logos-delivery-module/v0.4.2";
    delivery_module.inputs.logos-module-builder.follows = "logos-module-builder";
    # Core module dependency - must match metadata.json "dependencies".
    # Logos Storage. Basecamp 0.4.2 bundles v3.1.1 (its package downloader runs
    # a node; Forumer attaches to it there), so metadata.json accepts that too.
    # Forumer calls nothing that changed between the two.
    storage_module.url = "github:logos-co/logos-storage-module/v3.2.0";
    storage_module.inputs.logos-module-builder.follows = "logos-module-builder";
  };

  outputs = inputs@{ logos-module-builder, delivery_module, ... }:
    let
      forumer = logos-module-builder.lib.mkLogosQmlModule {
        src = ./.;
        configFile = ./metadata.json;
        flakeInputs = inputs;
      };

      # Delivery for Windows. The published delivery_module requires rln_module,
      # whose own dependencies have no Windows build, so it can't be installed
      # there (logos-co/logos-rln-module#17). This is the same source with that
      # one dependency made optional - what Delivery's own Windows CI builds and
      # runs as install-portable-rln-optional, which it doesn't publish. Enough
      # for logos.dev, which runs without RLN; logos.test needs RLN.
      # Drop it once the official package installs on Windows.
      deliveryMeta = builtins.fromJSON (builtins.readFile "${delivery_module}/metadata.json");
      deliveryMetaOptional = deliveryMeta // {
        dependencies = builtins.filter (d: d != "rln_module") deliveryMeta.dependencies;
        optional_dependencies = deliveryMeta.optional_dependencies ++ [ "rln_module" ];
      };
      deliveryMetaFile = builtins.toFile "metadata.json" (builtins.toJSON deliveryMetaOptional);
      deliveryWindows = ((import "${delivery_module}/flake.nix").outputs (delivery_module.inputs // {
        self = delivery_module;
        logos-module-builder = logos-module-builder // {
          lib = logos-module-builder.lib // {
            mkLogosModule = args: logos-module-builder.lib.mkLogosModule (args // {
              configFile = deliveryMetaFile;
              preConfigure = args.preConfigure + "cp -f ${deliveryMetaFile} metadata.json\n";
              tests = null;
            });
          };
        };
      })).packages.x86_64-windows;
      # The manifest, which is what Basecamp checks, is written from the
      # metadata.json in the library's source, not from configFile: point the
      # packager at the changed one. That has to be a file in this repo, so make
      # sure it still matches Delivery's.
      deliveryWindowsLib =
        if builtins.fromJSON (builtins.readFile ./nix/delivery-windows/metadata.json) != deliveryMetaOptional
        then throw "nix/delivery-windows/metadata.json is out of date with delivery_module's"
        else (deliveryWindows.lib-portable or deliveryWindows.lib) // { src = ./nix/delivery-windows; };
      bundlers = logos-module-builder.inputs;
    in
    forumer // {
      packages = forumer.packages // {
        x86_64-windows = forumer.packages.x86_64-windows // {
          delivery-lgx-portable =
            bundlers.nix-bundle-lgx.bundlers.x86_64-windows.portable deliveryWindowsLib;
          delivery-install-portable =
            bundlers.nix-bundle-logos-module-install.bundlers.x86_64-windows.portable deliveryWindowsLib;
        };
      };
    };
}
