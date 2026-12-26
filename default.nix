# nix-build            -> ./result/bin/gmm
# nix-env -if default.nix
{ pkgs ? import <nixpkgs> { } }:
pkgs.callPackage ./package.nix { }
