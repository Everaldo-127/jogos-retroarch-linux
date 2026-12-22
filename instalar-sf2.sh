#!/usr/bin/env bash
# Ubuntu 24.04 x86_64. Execute como usuário normal, na sessão gráfica.
set -euo pipefail
umask 077
falha() { echo "Erro: $*" >&2; exit 1; }
(( EUID != 0 )) || falha "Execute sem sudo. O instalador pede a senha se necessário."
[[ $(uname -m) == x86_64 ]] || falha "Este núcleo requer Linux x86_64."
rom="$HOME/ROMs/arcade/sf2.zip"
base="$HOME/.local/share"
core="$base/retroarch/cores/fbneo_libretro.so"
launcher="$HOME/.local/bin/retroarch-sf2"
jogar() {
  [[ -n ${DISPLAY:-}${WAYLAND_DISPLAY:-} ]] || falha "Abra um terminal na sessão gráfica."
  mkdir -p "$HOME/.cache"
  exec retroarch --verbose -L "$core" "$rom" > >(tee "$HOME/.cache/abrir-sf2.log") 2>&1
}
if [[ ${1:-} == --jogar ]]; then jogar; fi
src="$HOME/sf2.zip"
[[ -f "$src" ]] || src="$rom"
[[ -r "$src" ]] || falha "Coloque sf2.zip em $HOME e tente novamente."
if [[ -e "$rom" ]] && ! cmp -s "$src" "$rom"; then
  falha "As duas cópias de sf2.zip são diferentes. Preserve a desejada em $HOME e mova a outra para backup."
fi
pacotes=()
for par in retroarch:retroarch curl:curl unzip:unzip xdg-user-dir:xdg-user-dirs; do
  command -v "${par%:*}" >/dev/null || pacotes+=("${par#*:}")
done
if (( ${#pacotes[@]} )); then
  sudo apt-get update
  sudo apt-get install -y "${pacotes[@]}"
fi
unzip -tq "$src" || falha "ZIP do jogo inválido."
downloads=$(xdg-user-dir DOWNLOAD || true)
desktop=$(xdg-user-dir DESKTOP || true)
[[ -n "$downloads" && "$downloads" != "$HOME" ]] || downloads="$HOME/Downloads"
[[ -n "$desktop" && "$desktop" != "$HOME" ]] || desktop="$HOME/Área de trabalho"
mkdir -p "$downloads" "$desktop" "${rom%/*}" "${core%/*}" "${launcher%/*}" "$base/applications"
tmp=$(mktemp -d "$downloads/.sf2.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
zip="$downloads/fbneo_libretro.so.zip"
url=https://buildbot.libretro.com/nightly/linux/x86_64/latest/fbneo_libretro.so.zip
echo "Baixando FinalBurn Neo em $downloads..."
if curl --proto '=https' --proto-redir '=https' -fL --connect-timeout 12 --retry 2 "$url" -o "$tmp/core.zip" &&
   unzip -tq "$tmp/core.zip" && unzip -p "$tmp/core.zip" fbneo_libretro.so > "$tmp/core" && [[ -s "$tmp/core" ]]; then
  mv -fT "$tmp/core.zip" "$zip"
  mv -fT "$tmp/core" "$core"
elif [[ -s "$core" ]]; then
  echo "Download indisponível. Usando o núcleo já instalado." >&2
else
  falha "Não foi possível obter o FinalBurn Neo. Confira a conexão e execute novamente."
fi
if [[ ! -e "$rom" ]]; then cp -n "$src" "$rom"; fi
if [[ ! "$0" -ef "$launcher" ]]; then install -m 755 "$0" "$launcher"; fi
cat > "$tmp/Street-Fighter-II.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Street Fighter II
Icon=retroarch
Exec="$launcher" --jogar
Terminal=false
Categories=Game;Emulator;
EOF
for dir in "$base/applications" "$desktop"; do
  icon="$dir/Street-Fighter-II.desktop"
  install -m 755 "$tmp/Street-Fighter-II.desktop" "$icon"
done
gio set "$icon" metadata::trusted true 2>/dev/null || echo "Se solicitado, escolha Confiar e executar no ícone."
rm -rf -- "$tmp"
trap - EXIT
echo "Abrindo Street Fighter II. Ficha: Shift direito | Iniciar: Enter | Menu: F1"
jogar
