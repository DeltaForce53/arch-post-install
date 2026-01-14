#!/bin/bash

# --- Couleurs pour l'interface ---
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}#################################################"
echo -e "#    SCRIPT POST-INSTALLATION ARCH LINUX (x86_64) #"
echo -e "#################################################${NC}\n"

# --- Vérification des droits root ---
if [ "$EUID" -ne 0 ]; then 
  echo -e "${YELLOW}Veuillez lancer le script avec sudo.${NC}"
  exit
fi

# --- 1. Optimisation de Pacman ---
echo -e "${GREEN}[1/8] Optimisation de Pacman...${NC}"
sed -i 's/#Color/Color\nILoveCandy/' /etc/pacman.conf
sed -i 's/#ParallelDownloads = 5/ParallelDownloads = 10/' /etc/pacman.conf
pacman -Sy --noconfirm

# --- 2. Mise à jour des Mirrors (Reflector) ---
echo -e "${GREEN}[2/8] Optimisation des miroirs de téléchargement...${NC}"
pacman -S --noconfirm reflector
reflector --latest 10 --protocol https --sort rate --save /etc/pacman.d/mirrorlist

# --- 3. Installation de Yay (AUR Helper) ---
echo -e "${GREEN}[3/8] Installation de Yay (AUR)...${NC}"
pacman -S --needed --noconfirm base-devel git
sudo -u $SUDO_USER bash <<EOF
cd /tmp
git clone https://aur.archlinux.org/yay.git
cd yay
makepkg -si --noconfirm
EOF

# --- 4. Drivers Graphiques (Interactif) ---
echo -e "${YELLOW}Quel GPU utilisez-vous ?${NC}"
echo "1) NVIDIA"
echo "2) AMD"
echo "3) Intel"
echo "4) Passer (VM ou déjà fait)"
read -p "Choix [1-4]: " gpu_choice

case $gpu_choice in
    1) pacman -S --noconfirm nvidia nvidia-utils nvidia-settings ;;
    2) pacman -S --noconfirm xf86-video-amdgpu libva-mesa-driver ;;
    3) pacman -S --noconfirm vulkan-intel intel-media-driver ;;
    *) echo "Passage à l'étape suivante..." ;;
esac

# --- 5. Microcode CPU ---
echo -e "${GREEN}[5/8] Installation du Microcode...${NC}"
lscpu | grep -q "Intel" && pacman -S --noconfirm intel-ucode
lscpu | grep -q "AMD" && pacman -S --noconfirm amd-ucode

# --- 6. Installation des logiciels essentiels ---
echo -e "${GREEN}[6/8] Installation des outils indispensables...${NC}"
APPS="firefox vlc fastfetch htop btop ufw pipewire-pulse pavucontrol bluez bluez-utils ttf-jetbrains-mono-nerd bash-completion"
pacman -S --noconfirm $APPS

# Activation du Bluetooth
systemctl enable --now bluetooth

# --- 7. Pare-feu (UFW) ---
echo -e "${GREEN}[7/8] Configuration du pare-feu...${NC}"
systemctl enable --now ufw
ufw default deny incoming
ufw default allow outgoing
ufw enable

# --- 8. Nettoyage et Finalisation ---
echo -e "${GREEN}[8/8] Nettoyage du cache...${NC}"
pacman -S --noconfirm pacman-contrib
systemctl enable --now paccache.timer

echo -e "\n${BLUE}#################################################"
echo -e "#         INSTALLATION TERMINÉE !               #"
echo -e "#   Il est recommandé de redémarrer le PC.      #"
echo -e "#################################################${NC}"

read -p "Voulez-vous redémarrer maintenant ? (o/n) : " reboot_choice
if [[ "$reboot_choice" =~ ^[Oo]$ ]]; then
    reboot
fi
