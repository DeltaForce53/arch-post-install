#!/bin/bash
# Test de Zed
# --- Couleurs et Style ---
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${BLUE}====================================================="
echo -e "   ARCH LINUX POST-INSTALLATION SCRIPT (x86_64)      "
echo -e "=====================================================${NC}\n"

# --- Vérification Root ---
if [ "$EUID" -ne 0 ]; then
  echo -e "${YELLOW}Veuillez lancer ce script avec sudo : sudo ./post-install.sh${NC}"
  exit 1
fi

REAL_USER=$SUDO_USER
USER_HOME=$(eval echo ~$REAL_USER)

# --- 1. Optimisation de Pacman ---
echo -e "${CYAN}[1/9] Optimisation de Pacman...${NC}"
sed -i 's/#Color/Color\nILoveCandy/' /etc/pacman.conf
sed -i 's/#ParallelDownloads = 5/ParallelDownloads = 10/' /etc/pacman.conf
pacman -Sy --noconfirm

# --- 2. Reflector (Miroirs rapides) ---
echo -e "${CYAN}[2/9] Recherche des miroirs les plus rapides...${NC}"
pacman -S --noconfirm reflector
reflector --latest 15 --protocol https --sort rate --save /etc/pacman.d/mirrorlist

# --- 3. Installation de Yay (AUR Helper) ---
echo -e "${CYAN}[3/9] Installation de Yay (AUR Helper)...${NC}"
pacman -S --needed --noconfirm base-devel git
if ! command -v yay &> /dev/null; then
    sudo -u $REAL_USER bash <<EOF
    cd /tmp
    git clone https://aur.archlinux.org/yay.git
    cd yay
    makepkg -si --noconfirm
EOF
fi

# --- 4. Pilotes Graphiques & Microcode ---
echo -e "${CYAN}[4/9] Matériel et Microcode...${NC}"
# Détection CPU
lscpu | grep -q "Intel" && pacman -S --noconfirm intel-ucode
lscpu | grep -q "AMD" && pacman -S --noconfirm amd-ucode

# Choix GPU
echo -e "${YELLOW}Quel GPU utilisez-vous ?${NC}"
PS3='Sélectionnez votre GPU : '
options=("NVIDIA" "AMD" "Intel" "Passer")
select opt in "${options[@]}"
do
    case $opt in
        "NVIDIA")
            pacman -S --noconfirm nvidia nvidia-utils nvidia-settings
            break
            ;;
        "AMD")
            pacman -S --noconfirm xf86-video-amdgpu libva-mesa-driver vulkan-radeon
            break
            ;;
        "Intel")
            pacman -S --noconfirm vulkan-intel intel-media-driver
            break
            ;;
        "Passer")
            break
            ;;
        *) echo "Option invalide $REPLY";;
    esac
done

# --- 5. Audio et Bluetooth ---
echo -e "${CYAN}[5/9] Configuration Audio & Bluetooth...${NC}"
pacman -S --noconfirm pipewire pipewire-pulse pipewire-alsa pipewire-jack pavucontrol bluez bluez-utils
systemctl enable --now bluetooth

# --- 6. Logiciels de base ---
echo -e "${CYAN}[6/9] Installation des logiciels essentiels...${NC}"
pacman -S --noconfirm firefox vlc fastfetch htop btop ufw ttf-jetbrains-mono-nerd bash-completion wget unzip

# --- 7. Sécurité (Pare-feu) ---
echo -e "${CYAN}[7/9] Activation du Pare-feu (UFW)...${NC}"
systemctl enable --now ufw
ufw default deny incoming
ufw default allow outgoing
ufw enable

# --- 8. Section Spécifique GNOME ---
echo -e "\n${YELLOW}Utilisez-vous GNOME ? (o/n)${NC}"
read -r gnome_answer
if [[ "$gnome_answer" =~ ^[Oo]$ ]]; then
    echo -e "${GREEN}>>> Configuration de GNOME pour l'utilisateur $REAL_USER...${NC}"

    # Installation des outils GNOME
    pacman -S --noconfirm gnome-tweaks gnome-shell-extensions
    sudo -u $REAL_USER yay -S --noconfirm extension-manager gnome-shell-extension-dash-to-dock gnome-shell-extension-blur-my-shell gnome-shell-extension-appindicator

    # Application des réglages via gsettings (en tant qu'utilisateur)
    sudo -u $REAL_USER dbus-launch gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
    sudo -u $REAL_USER dbus-launch gsettings set org.gnome.desktop.interface clock-show-weekday true
    sudo -u $REAL_USER dbus-launch gsettings set org.gnome.desktop.interface clock-show-seconds true
    sudo -u $REAL_USER dbus-launch gsettings set org.gnome.desktop.wm.preferences button-layout 'appmenu:minimize,maximize,close'
    sudo -u $REAL_USER dbus-launch gsettings set org.gnome.desktop.interface font-name 'JetBrainsMono Nerd Font 10'
    sudo -u $REAL_USER dbus-launch gsettings set org.gnome.desktop.peripherals.touchpad tap-to-click true

    echo -e "${GREEN}GNOME a été optimisé (Boutons min/max, Dark Mode, Polices).${NC}"
fi

# --- 9. Nettoyage Final ---
echo -e "${CYAN}[9/9] Nettoyage...${NC}"
pacman -S --noconfirm pacman-contrib
systemctl enable --now paccache.timer
pacman -Sc --noconfirm

echo -e "\n${BLUE}====================================================="
echo -e "      POST-INSTALLATION TERMINÉE AVEC SUCCÈS         "
echo -e "=====================================================${NC}"

echo -e "${YELLOW}Il est fortement conseillé de redémarrer pour appliquer les changements.${NC}"
read -p "Redémarrer maintenant ? (o/n) : " reboot_now
if [[ "$reboot_now" =~ ^[Oo]$ ]]; then
    reboot
fi
