# Chico-Ice

Desktop para Arch Linux com Hyprland, Caelestia e Quickshell. Inclui barra superior de vidro escuro, dock com favoritos, visão das áreas de trabalho, player com espectro de áudio, tela idle e bloqueio. O login do SDDM e as animações do Plymouth são opcionais.

![Prévia do login em modo de teste](docs/login.png)

## Instalação do desktop

A base usada foi Hyprland 0.57.2 com configuração Lua, Caelestia Shell 2.6.0, CLI 1.1.4, Quickshell 0.3.2 e Qt 6.12.1. O instalador copia a base de `/etc/xdg/quickshell/caelestia` e aplica as mudanças do projeto. Outras versões podem exigir ajustes.

Instale `caelestia-shell` e `caelestia-cli` compatíveis com o Quickshell da sua distribuição. No Arch, confira também os pacotes abaixo.

```bash
sudo pacman -S --needed base-devel python python-pillow fftw libpulse ffmpeg hyprland qt6-multimedia qt6-tools qt6-declarative kitty konsole dolphin krunner cmatrix wireplumber pavucontrol papirus-icon-theme polkit-kde-agent
```

Na pasta do repositório, rode como usuário comum. O primeiro comando compila os programas em uma pasta temporária e verifica as animações. O segundo gera uma árvore para inspeção sem alterar a sessão.

```bash
python install.py --check
python install.py --stage /tmp/chico-teste --name "Seu nome"
```

Para aplicar, de preferência em outra sessão ou TTY, use o comando abaixo. Sem `--name` aparece o nome da conta.

```bash
python install.py --install --name "Seu nome"
```

O instalador substitui a pasta do Caelestia em Quickshell e os arquivos correspondentes em `home/`, incluindo atalhos do Hyprland e configuração do Kitty. Guarda os anteriores em `~/.local/state/chico-ice/backup-*`. A ativação do bloqueio mostra notificações por padrão. Para ocultar o conteúdo, altere `lock.hideNotifs` para `true` em `~/.config/caelestia/shell.json`.

### Ativação

Entre no Hyprland e rode uma vez.

```bash
systemctl --user daemon-reload
systemctl --user enable --now ice-login-audio.path ice-login-audio.service
caelestia wallpaper -f "$HOME/.local/share/wallpapers/arch-ice/vidro-azul.png" -N
```

O serviço prepara capas e espectros de `~/Músicas/Midea/Main`. A pasta `Login` só é publicada se você ativar a opção descrita no [guia do sistema](docs/sistema.md). A música do desktop começa pausada. O espectro da tela idle lê a saída de áudio durante a reprodução. O nome e o tempo de outros players dependem de MPRIS.

### Atalhos

| Teclas | Ação |
|---|---|
| Super + Espaço / Alt + Espaço | Iniciar / KRunner |
| Super + W / Super + G | Papel de parede / visão geral |
| Super + Enter / Super + Shift + Enter | Konsole / Kitty |
| Super + L / Super + Shift + I | Bloquear / prévia idle |
| Super + M / Super + Alt + W | Player / barras de frequência |
| Super + F10, F11, F12 | Anterior, pausa ou reprodução, próxima |
| Super + Alt + P / Home / L | Transparência, Matrix ou órbita |
| Super + 1 a 9 | Trocar de área de trabalho |

Use o botão direito para fixar e desafixar aplicativos no dock. Com `~/.local/bin` no PATH, use `fetch3d` para a logo giratória e `img arquivo.png` para visualizar imagens.

### Como voltar

Desative as unidades com `systemctl --user disable --now ice-login-audio.path ice-login-audio.service`. Fora da sessão Hyprland, mova a pasta atual `~/.config/quickshell/caelestia` para outro local e copie o conteúdo do backup escolhido para sua pasta pessoal, preservando os caminhos ocultos. Arquivos novos sem versão anterior permanecem no disco. Veja a lista em `home/` e os binários gerados em `~/.local/bin/{fetch,ice-spectrum}`.

## Fontes e créditos

- [Caelestia Shell](https://github.com/caelestia-dots/shell), com alterações em QML, sob GPLv3. Consulte [LICENSE](LICENSE).
- [Lucide](https://lucide.dev), com [licenças dos ícones](home/.config/quickshell/caelestia/assets/arch-ice/lucide/LICENSE).
- [fetch de areofyl](https://github.com/areofyl/fetch), com [licença ISC](src/fetch/LICENSE).
- [Arch Linux](https://archlinux.org/art/) fornece a marca e o símbolo. Projeto independente.
- Os geradores em `src/` usam Python, rsvg-convert e o arquivo `/usr/share/pixmaps/archlinux-logo.png`. Os quadros já vêm renderizados. Ao recriar, sincronize os quadros 44 a 96 em `system/arch-ice/tiles` e os arquivos de energia na pasta correspondente do Quickshell.
