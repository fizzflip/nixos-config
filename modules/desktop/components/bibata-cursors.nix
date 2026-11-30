pkgs:
pkgs.runCommand "bibata-cursors-trimmed-${pkgs.bibata-cursors.version}" { } ''
  mkdir -p $out/share/icons
  cp -r ${pkgs.bibata-cursors}/share/icons/Bibata-Modern-Classic $out/share/icons/
  cp -r ${pkgs.bibata-cursors}/share/icons/Bibata-Modern-Ice $out/share/icons/
''
