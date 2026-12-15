# Login, música e boot opcionais

O desktop funciona sem estes passos. O nome interno dos temas continua sendo `arch-ice` e `ice-tiles` para manter compatibilidade. Os comandos partem da raiz do repositório.

## SDDM com Qt 6

Teste em uma sessão gráfica antes de ativar. A prévia usa o tema real e pode tocar música se já houver uma playlist configurada.

```bash
sddm-greeter-qt6 --test-mode --theme "$PWD/system/arch-ice"
```

Se o SDDM já for o gerenciador de login e os destinos ainda não existirem, instale desta forma. Em uma instalação anterior, faça backup dos destinos antes de atualizar. Confira conflitos com outras definições de Current em /etc/sddm.conf e /etc/sddm.conf.d.

```bash
sudo install -d /etc/sddm.conf.d /usr/share/sddm/themes
sudo cp -r system/arch-ice /usr/share/sddm/themes/
printf '[Theme]\nCurrent=arch-ice\n' | sudo tee /etc/sddm.conf.d/95-chico-ice.conf
```

A mudança entra no próximo login pelo SDDM. Para desfazer, remova apenas a configuração criada e restaure o tema anterior. Os arquivos de brilho e volume em `system/` são exemplos para adaptação. O brilho usa o dispositivo intel_backlight e o volume inicial de 80% também desativa o mudo. Substitua @USER@ antes de usar. Nenhum dos dois é ativado automaticamente.

## Música do login

Em máquina pessoal com um único responsável pela playlist, use os comandos abaixo para disponibilizar a pasta Login ao SDDM. **Qualquer conta local poderá ler a cópia das músicas e capas.** Use diretórios novos e exclusivos. A sincronização remove arquivos da cópia quando deixam de existir na origem.

```bash
sudo install -d -m 755 /var/lib/arch-ice-login/media
sudo install -d -m 755 -o "$USER" /var/lib/arch-ice-login/media/{Login,Waves}
touch ~/.config/caelestia/publish-login
systemctl --user restart ice-login-audio.service
```

Coloque as músicas em `~/Músicas/Midea/Login`. A reprodução começa em uma faixa aleatória a 25% depois da expansão da janela. Para desativar, remova o marcador publish-login e retire as cópias públicas dos diretórios Login e Waves.

## Plymouth

O tema em `system/ice-tiles` exibe a primeira parte da animação. O SDDM continua a sequência a partir do quadro 44. Mantenha a saída padrão `plymouth quit`. A opção `--retain-splash` coincidiu com travamentos na inicialização do Xorg na máquina original.

Só prossiga se o Plymouth já funcionar e houver uma entrada de recuperação testada. No Arch com mkinitcpio, anote o tema atual, confira o espaço em /boot e mantenha uma cópia da configuração anterior. Não copie parâmetros de disco de outro computador.

```bash
plymouth-set-default-theme
df -h /boot
sudo cp -r system/ice-tiles /usr/share/plymouth/themes/
sudo plymouth-set-default-theme ice-tiles
sudo mkinitcpio -P
```

Confira se todas as imagens foram geradas sem erros antes de reiniciar. Para reverter, selecione o tema anterior e regenere as imagens. Se a tela travar, edite temporariamente a entrada de boot, retire `quiet splash` e acrescente `plymouth.enable=0`. O instalador do desktop não altera a partição de boot, o kernel ou os serviços de sistema.
