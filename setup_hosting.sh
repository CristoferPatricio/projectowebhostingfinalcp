#!/bin/bash
# =============================================================
#  PROYECTO HOSTING WEB - Redes de Datos 1
#  Universidad Da Vinci de Guatemala
#  Script de automatizacion completa
#  IP del servidor: 40.82.177.102
# =============================================================
# Uso: sudo bash setup_hosting.sh
# =============================================================

set -e

SERVER_IP="40.82.177.102"

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log()  { echo -e "${GREEN}[OK]${NC}  $1"; }
info() { echo -e "${BLUE}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
err()  { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

# ─────────────────────────────────────────────
# VERIFICAR ROOT
# ─────────────────────────────────────────────
if [ "$EUID" -ne 0 ]; then
  err "Ejecuta el script como root: sudo bash setup_hosting.sh"
fi

echo ""
echo "============================================="
echo "  INSTALACION HOSTING WEB - Da Vinci GT"
echo "  Servidor: $SERVER_IP"
echo "============================================="
echo ""

# ─────────────────────────────────────────────
# 1. ACTUALIZAR SISTEMA
# ─────────────────────────────────────────────
info "Actualizando paquetes del sistema..."
apt-get update -qq && apt-get upgrade -y -qq
log "Sistema actualizado"

# ─────────────────────────────────────────────
# 2. INSTALAR PAQUETES
# ─────────────────────────────────────────────
info "Instalando Apache2, vsftpd, bind9, openssh-server..."
apt-get install -y -qq \
    apache2 \
    vsftpd \
    bind9 \
    bind9utils \
    bind9-doc \
    openssh-server \
    openssl \
    curl \
    ufw
log "Paquetes instalados"

# ─────────────────────────────────────────────
# 3. DEFINIR USUARIOS Y DOMINIOS
# ─────────────────────────────────────────────
# Formato: "usuario:password:dominio_carpeta"
declare -a USUARIOS=(
    "patito:Patito2024!:patito"
    "gato:Gato2024!:gato"
    "perro:Perro2024!:perro"
)

# ─────────────────────────────────────────────
# 4. CONFIGURAR SSH
# ─────────────────────────────────────────────
info "Configurando SSH..."

# Backup del config original
cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak 2>/dev/null || true

cat > /etc/ssh/sshd_config << 'SSHEOF'
Port 22
Protocol 2
HostKey /etc/ssh/ssh_host_rsa_key
HostKey /etc/ssh/ssh_host_ecdsa_key
HostKey /etc/ssh/ssh_host_ed25519_key

LoginGraceTime 2m
PermitRootLogin no
StrictModes yes
MaxAuthTries 6
MaxSessions 10

PubkeyAuthentication yes
PasswordAuthentication yes
PermitEmptyPasswords no
ChallengeResponseAuthentication no

UsePAM yes
X11Forwarding no
PrintMotd no

AcceptEnv LANG LC_*
Subsystem sftp /usr/lib/openssh/sftp-server
SSHEOF

systemctl restart ssh
systemctl enable ssh
log "SSH configurado y habilitado"

# ─────────────────────────────────────────────
# 5. CREAR USUARIOS Y ESTRUCTURA DE DIRECTORIOS
# ─────────────────────────────────────────────
info "Creando usuarios y directorios web..."

for entry in "${USUARIOS[@]}"; do
    IFS=':' read -r USER PASS FOLDER <<< "$entry"

    # Crear usuario del sistema si no existe
    if ! id "$USER" &>/dev/null; then
        useradd -m -s /bin/bash "$USER"
    fi
    echo "$USER:$PASS" | chpasswd

    # Estructura de directorios
    WEB_DIR="/var/www/$FOLDER"
    USER_HOME="/home/$USER"

    mkdir -p "$WEB_DIR/public_html"
    mkdir -p "$WEB_DIR/logs"

    # Enlace simbolico en home del usuario -> su carpeta web
    ln -sf "$WEB_DIR/public_html" "$USER_HOME/public_html" 2>/dev/null || true

    # Permisos: el usuario es dueno de su carpeta web
    chown -R "$USER":"$USER" "$WEB_DIR"
    chmod -R 755 "$WEB_DIR"

    # Crear pagina web de demo para cada usuario
    cat > "$WEB_DIR/public_html/index.html" << HTMLEOF
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Sitio de $USER - Hosting Da Vinci</title>
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body {
      font-family: 'Segoe UI', sans-serif;
      background: linear-gradient(135deg, #0f2027, #203a43, #2c5364);
      min-height: 100vh;
      display: flex;
      align-items: center;
      justify-content: center;
      color: white;
    }
    .card {
      background: rgba(255,255,255,0.1);
      backdrop-filter: blur(10px);
      border: 1px solid rgba(255,255,255,0.2);
      border-radius: 20px;
      padding: 50px 60px;
      text-align: center;
      max-width: 500px;
    }
    .avatar {
      width: 80px; height: 80px;
      background: linear-gradient(45deg, #00c6ff, #0072ff);
      border-radius: 50%;
      margin: 0 auto 20px;
      display: flex; align-items: center; justify-content: center;
      font-size: 36px;
    }
    h1 { font-size: 2rem; margin-bottom: 10px; }
    .badge {
      display: inline-block;
      background: rgba(0,198,255,0.3);
      border: 1px solid #00c6ff;
      border-radius: 20px;
      padding: 4px 16px;
      font-size: 0.85rem;
      margin-bottom: 20px;
      color: #00c6ff;
    }
    p { opacity: 0.8; line-height: 1.6; margin-bottom: 16px; }
    .info-grid {
      display: grid;
      grid-template-columns: 1fr 1fr;
      gap: 12px;
      margin-top: 24px;
    }
    .info-item {
      background: rgba(255,255,255,0.08);
      border-radius: 10px;
      padding: 12px;
    }
    .info-item .label { font-size: 0.7rem; opacity: 0.6; text-transform: uppercase; }
    .info-item .value { font-size: 1rem; font-weight: 600; color: #00c6ff; }
    footer { margin-top: 30px; font-size: 0.75rem; opacity: 0.5; }
  </style>
</head>
<body>
  <div class="card">
    <div class="avatar">&#127968;</div>
    <h1>Hola, soy $USER</h1>
    <span class="badge">Hosting Activo</span>
    <p>Este es mi sitio web alojado en el servidor de hosting del proyecto de Redes de Datos 1.</p>
    <p>Puedo modificar estos archivos directamente via FTP desde mi cuenta personal.</p>
    <div class="info-grid">
      <div class="info-item">
        <div class="label">Usuario</div>
        <div class="value">$USER</div>
      </div>
      <div class="info-item">
        <div class="label">Servidor</div>
        <div class="value">$SERVER_IP</div>
      </div>
      <div class="info-item">
        <div class="label">Servicio</div>
        <div class="value">Apache2</div>
      </div>
      <div class="info-item">
        <div class="label">FTP</div>
        <div class="value">vsftpd</div>
      </div>
    </div>
    <footer>Universidad Da Vinci de Guatemala &bull; Redes de Datos 1</footer>
  </div>
</body>
</html>
HTMLEOF

    log "Usuario '$USER' creado | Web: $WEB_DIR/public_html"
done

# ─────────────────────────────────────────────
# 6. CONFIGURAR APACHE2 (HTTP)
# ─────────────────────────────────────────────
info "Configurando Apache2..."

# Habilitar mod_rewrite y vhost_alias
a2enmod rewrite vhost_alias 2>/dev/null || true

# Deshabilitar sitio default
a2dissite 000-default.conf 2>/dev/null || true

# Crear Virtual Host para cada usuario
for entry in "${USUARIOS[@]}"; do
    IFS=':' read -r USER PASS FOLDER <<< "$entry"

    cat > "/etc/apache2/sites-available/${FOLDER}.conf" << APACHEEOF
<VirtualHost *:80>
    ServerName ${FOLDER}.local
    ServerAlias www.${FOLDER}.local

    DocumentRoot /var/www/${FOLDER}/public_html
    DirectoryIndex index.html index.htm index.php

    ErrorLog /var/www/${FOLDER}/logs/error.log
    CustomLog /var/www/${FOLDER}/logs/access.log combined

    <Directory /var/www/${FOLDER}/public_html>
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>
</VirtualHost>
APACHEEOF

    a2ensite "${FOLDER}.conf" 2>/dev/null || true
    log "VirtualHost Apache configurado: ${FOLDER}.local"
done

# Sitio principal (acceso por IP directa)
cat > "/etc/apache2/sites-available/hosting-principal.conf" << 'MAINEOF'
<VirtualHost *:80>
    ServerName localhost
    DocumentRoot /var/www/html

    <Directory /var/www/html>
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>
</VirtualHost>
MAINEOF

# Pagina principal del hosting
cat > "/var/www/html/index.html" << MAINHTML
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <title>Hosting Da Vinci - Panel Principal</title>
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body { font-family: 'Segoe UI', sans-serif; background: #0a0a0a; color: white; }
    header {
      background: linear-gradient(90deg, #00c6ff, #0072ff);
      padding: 20px 40px;
      display: flex; align-items: center; gap: 16px;
    }
    header h1 { font-size: 1.8rem; }
    header span { font-size: 0.9rem; opacity: 0.8; }
    .hero {
      text-align: center;
      padding: 60px 20px 40px;
      background: radial-gradient(ellipse at center, #0d1f3c 0%, #0a0a0a 70%);
    }
    .hero h2 { font-size: 2.5rem; margin-bottom: 12px; }
    .hero p { opacity: 0.6; font-size: 1.1rem; }
    .ip-badge {
      display: inline-block;
      background: #00c6ff22;
      border: 1px solid #00c6ff55;
      border-radius: 30px;
      padding: 8px 24px;
      margin-top: 16px;
      font-family: monospace;
      font-size: 1.1rem;
      color: #00c6ff;
    }
    .sites {
      display: flex;
      gap: 20px;
      justify-content: center;
      flex-wrap: wrap;
      padding: 40px 20px;
    }
    .site-card {
      background: #111;
      border: 1px solid #222;
      border-radius: 16px;
      padding: 30px;
      width: 200px;
      text-align: center;
      transition: transform 0.2s, border-color 0.2s;
    }
    .site-card:hover { transform: translateY(-4px); border-color: #00c6ff; }
    .site-card .icon { font-size: 2.5rem; margin-bottom: 12px; }
    .site-card h3 { font-size: 1.1rem; margin-bottom: 6px; }
    .site-card p { font-size: 0.8rem; opacity: 0.5; }
    .services {
      display: flex;
      justify-content: center;
      gap: 16px;
      flex-wrap: wrap;
      padding: 20px;
    }
    .svc { background: #111; border: 1px solid #333; border-radius: 8px; padding: 10px 20px; font-size: 0.85rem; }
    .svc .dot { display: inline-block; width: 8px; height: 8px; background: #00ff88; border-radius: 50%; margin-right: 6px; }
    footer { text-align: center; padding: 30px; opacity: 0.3; font-size: 0.8rem; border-top: 1px solid #111; }
  </style>
</head>
<body>
  <header>
    <div>&#127760;</div>
    <div><h1>Hosting Da Vinci</h1><span>Servidor de Hosting - Redes de Datos 1</span></div>
  </header>
  <div class="hero">
    <h2>Panel Principal del Hosting</h2>
    <p>Servidor operando con Apache2, vsftpd, BIND9 y SSH</p>
    <div class="ip-badge">$SERVER_IP</div>
  </div>
  <div class="sites">
    <div class="site-card"><div class="icon">&#128032;</div><h3>patito</h3><p>patito.local</p></div>
    <div class="site-card"><div class="icon">&#128049;</div><h3>gato</h3><p>gato.local</p></div>
    <div class="site-card"><div class="icon">&#128054;</div><h3>perro</h3><p>perro.local</p></div>
  </div>
  <div class="services">
    <div class="svc"><span class="dot"></span>HTTP - Apache2 :80</div>
    <div class="svc"><span class="dot"></span>FTP - vsftpd :21</div>
    <div class="svc"><span class="dot"></span>DNS - BIND9 :53</div>
    <div class="svc"><span class="dot"></span>SSH - OpenSSH :22</div>
  </div>
  <footer>Universidad Da Vinci de Guatemala &bull; Redes de Datos 1 &bull; $SERVER_IP</footer>
</body>
</html>
MAINHTML

a2ensite hosting-principal.conf 2>/dev/null || true
systemctl restart apache2
systemctl enable apache2
log "Apache2 configurado y habilitado"

# ─────────────────────────────────────────────
# 7. CONFIGURAR vsftpd (FTP)
# ─────────────────────────────────────────────
info "Configurando vsftpd (FTP)..."

# Lista de usuarios que pueden usar FTP
FTP_USERLIST="/etc/vsftpd.userlist"
> "$FTP_USERLIST"
for entry in "${USUARIOS[@]}"; do
    IFS=':' read -r USER PASS FOLDER <<< "$entry"
    echo "$USER" >> "$FTP_USERLIST"
done

# Configuracion principal de vsftpd
cat > /etc/vsftpd.conf << 'FTPEOF'
listen=YES
listen_ipv6=NO
anonymous_enable=NO
local_enable=YES
write_enable=YES
local_umask=022
dirmessage_enable=YES
use_localtime=YES
xferlog_enable=YES
xferlog_file=/var/log/vsftpd.log
connect_from_port_20=YES
idle_session_timeout=600
data_connection_timeout=120
ftpd_banner=Bienvenido al Hosting Da Vinci GT - FTP Server

# Chroot: cada usuario solo ve SU carpeta
chroot_local_user=YES
allow_writeable_chroot=YES
secure_chroot_dir=/var/run/vsftpd/empty

# Solo usuarios en la lista pueden entrar
userlist_enable=YES
userlist_file=/etc/vsftpd.userlist
userlist_deny=NO

# Rango de puertos pasivos
pasv_enable=YES
pasv_min_port=40000
pasv_max_port=50000
pasv_address=40.82.177.102

pam_service_name=vsftpd
FTPEOF

# Asegurar directorio para chroot
mkdir -p /var/run/vsftpd/empty

# Ajustar directorios home para chroot correcto
# El home del usuario FTP sera su carpeta public_html
for entry in "${USUARIOS[@]}"; do
    IFS=':' read -r USER PASS FOLDER <<< "$entry"

    # Modificar home del usuario a su carpeta web
    usermod -d "/var/www/$FOLDER/public_html" "$USER"

    # Asegurar permisos correctos para chroot
    chown root:root "/var/www/$FOLDER"
    chmod 755 "/var/www/$FOLDER"
    chown "$USER":"$USER" "/var/www/$FOLDER/public_html"
    chmod 755 "/var/www/$FOLDER/public_html"

    log "FTP configurado para '$USER' -> /var/www/$FOLDER/public_html"
done

systemctl restart vsftpd
systemctl enable vsftpd
log "vsftpd configurado y habilitado"

# ─────────────────────────────────────────────
# 8. CONFIGURAR BIND9 (DNS local)
# ─────────────────────────────────────────────
info "Configurando BIND9 (DNS)..."

# named.conf.local
cat > /etc/bind/named.conf.local << BINDEOF
// Zona local para el hosting
zone "hosting.local" {
    type master;
    file "/etc/bind/zones/db.hosting.local";
};

// Zona inversa
zone "177.82.40.in-addr.arpa" {
    type master;
    file "/etc/bind/zones/db.40.82.177";
};
BINDEOF

# Crear directorio de zonas
mkdir -p /etc/bind/zones

# Zona directa
cat > /etc/bind/zones/db.hosting.local << ZONEEOF
\$TTL    604800
@       IN      SOA     ns1.hosting.local. admin.hosting.local. (
                         2024010101  ; Serial
                         604800      ; Refresh
                         86400       ; Retry
                         2419200     ; Expire
                         604800 )    ; Negative Cache TTL

; Servidores de nombres
@       IN      NS      ns1.hosting.local.

; Registros A
ns1             IN      A       $SERVER_IP
@               IN      A       $SERVER_IP
servidor        IN      A       $SERVER_IP

; Sitios de los usuarios
patito          IN      A       $SERVER_IP
www.patito      IN      A       $SERVER_IP
gato            IN      A       $SERVER_IP
www.gato        IN      A       $SERVER_IP
perro           IN      A       $SERVER_IP
www.perro       IN      A       $SERVER_IP
ZONEEOF

# Zona inversa
cat > /etc/bind/zones/db.40.82.177 << REVEOF
\$TTL    604800
@       IN      SOA     ns1.hosting.local. admin.hosting.local. (
                         2024010101
                         604800
                         86400
                         2419200
                         604800 )

@       IN      NS      ns1.hosting.local.
102     IN      PTR     servidor.hosting.local.
REVEOF

# Verificar configuracion de BIND
named-checkconf /etc/bind/named.conf 2>/dev/null || warn "Revisa /etc/bind/named.conf"
named-checkzone hosting.local /etc/bind/zones/db.hosting.local 2>/dev/null || warn "Revisa zona directa"

systemctl restart bind9
systemctl enable bind9
log "BIND9 configurado y habilitado"

# ─────────────────────────────────────────────
# 9. FIREWALL (UFW)
# ─────────────────────────────────────────────
info "Configurando firewall UFW..."

ufw --force reset > /dev/null 2>&1
ufw default deny incoming > /dev/null 2>&1
ufw default allow outgoing > /dev/null 2>&1

ufw allow 22/tcp   comment 'SSH'
ufw allow 80/tcp   comment 'HTTP'
ufw allow 21/tcp   comment 'FTP Control'
ufw allow 53/tcp   comment 'DNS TCP'
ufw allow 53/udp   comment 'DNS UDP'
ufw allow 40000:50000/tcp comment 'FTP Pasivo'

ufw --force enable > /dev/null 2>&1
log "Firewall UFW configurado"

# ─────────────────────────────────────────────
# 10. HABILITAR AUTOSTART DE TODOS LOS SERVICIOS
# ─────────────────────────────────────────────
info "Habilitando autostart de servicios..."

for svc in ssh apache2 vsftpd bind9; do
    systemctl enable "$svc" > /dev/null 2>&1
    log "Autostart habilitado: $svc"
done

# ─────────────────────────────────────────────
# 11. RESUMEN FINAL
# ─────────────────────────────────────────────
echo ""
echo "============================================="
echo "  INSTALACION COMPLETADA"
echo "============================================="
echo ""
echo -e "${GREEN}SERVICIOS ACTIVOS:${NC}"
echo "  SSH     -> puerto 22"
echo "  HTTP    -> http://$SERVER_IP"
echo "  FTP     -> ftp://$SERVER_IP (puerto 21)"
echo "  DNS     -> $SERVER_IP (puerto 53)"
echo ""
echo -e "${GREEN}USUARIOS CREADOS:${NC}"
for entry in "${USUARIOS[@]}"; do
    IFS=':' read -r USER PASS FOLDER <<< "$entry"
    echo "  Usuario: $USER | Password: $PASS"
    echo "  Web: http://$SERVER_IP (VirtualHost: $FOLDER.local)"
    echo "  FTP: ftp://$USER:$PASS@$SERVER_IP"
    echo "  Directorio web: /var/www/$FOLDER/public_html"
    echo ""
done
echo -e "${YELLOW}PARA PROBAR LOS VIRTUAL HOSTS localmente:${NC}"
echo "  Agrega en /etc/hosts del cliente:"
echo "  $SERVER_IP  patito.local www.patito.local"
echo "  $SERVER_IP  gato.local   www.gato.local"
echo "  $SERVER_IP  perro.local  www.perro.local"
echo ""
echo -e "${YELLOW}VERIFICAR ESTADO DE SERVICIOS:${NC}"
echo "  systemctl status apache2 vsftpd bind9 ssh"
echo ""
echo "============================================="
