#!/bin/bash
# Налаштування детального логування
exec > >(tee -a /var/log/user-data.log | logger -t user-data -s 2>/dev/console) 2>&1

echo "[ІНФО] Початок виконання user_data скрипта - $(date)"

# 1. Ідемпотентне встановлення Apache2
if ! command -v apache2 &> /dev/null; then
  echo "[ІНФО] Встановлення вебсервера Apache2..."
  apt-get update -y
  apt-get install -y apache2
else
  echo "[ІНФО] Apache2 вже встановлений. Пропуск кроку."
fi

# 2. Налаштування порту
echo "[ІНФО] Зміна порту прослуховування на ${WEB_PORT}..."
sed -i "s/Listen 80/Listen ${WEB_PORT}/" /etc/apache2/ports.conf

# 3. Створення DocumentRoot та index.html
echo "[ІНФО] Створення директорії ${DOC_ROOT}..."
mkdir -p ${DOC_ROOT}

cat <<HTML > ${DOC_ROOT}/index.html
<!DOCTYPE html>
<html lang="uk">
<head>
  <meta charset="UTF-8">
  <title>Lab 3 Report - Mykhailo</title>
  <style>
    body {
      font-family: 'Segoe UI', Arial, sans-serif;
      background-color: #f4f7f6;
      text-align: center;
      padding-top: 40px;
      margin: 0;
    }
    .container {
      background-color: white;
      padding: 30px;
      border-radius: 15px;
      display: inline-block;
      box-shadow: 0 4px 15px rgba(0,0,0,0.1);
      max-width: 500px;
      border-top: 8px solid #23395d;
    }
    .logo {
      width: 120px;
      margin-bottom: 20px;
    }
    h1 { color: #23395d; margin-bottom: 10px; }
    .info {
      text-align: left;
      color: #444;
      font-size: 1.1em;
      line-height: 1.6;
      background: #f9f9f9;
      padding: 15px;
      border-radius: 8px;
    }
    strong { color: #23395d; }
    .footer { margin-top: 20px; font-size: 0.9em; color: #888; }
  </style>
</head>
<body>
  <div class="container">
    <img src="https://upload.wikimedia.org/wikipedia/commons/f/ff/Nulp_logo_ukr.svg" alt="NULP Logo" class="logo">

    <h1>Лабораторна робота №3</h1>
    <p style="color: #666;">Інфраструктура як код. Використання IaC підходу з AWS на прикладі Terraform</p>

    <div class="info">
      <p><strong>Student:</strong> Mykhailo Matsyshyn</p>
      <p><strong>Variant:</strong> 11</p>
      <p><strong>Prefix:</strong> ${STUDENT}</p>
      <p><strong>ServerName:</strong> ${SERVER_NAME}</p>
      <p><strong>DocumentRoot:</strong> ${DOC_ROOT}</p>
      <p><strong>Port:</strong> ${WEB_PORT}</p>
      <p><strong>Deployed:</strong> $(date)</p>
    </div>

    <div class="footer">
      Lviv Polytechnic National University
    </div>
  </div>
</body>
</html>
HTML

# Права доступу
chown -R www-data:www-data ${DOC_ROOT}
chmod -R 755 ${DOC_ROOT}

# 4. Налаштування VirtualHost
VHOST_CONF="/etc/apache2/sites-available/custom-site.conf"
cat <<VHOST > $VHOST_CONF
<VirtualHost *:${WEB_PORT}>
  ServerName ${SERVER_NAME}
  DocumentRoot ${DOC_ROOT}
  ErrorLog $${APACHE_LOG_DIR}/custom_error.log
  CustomLog $${APACHE_LOG_DIR}/custom_access.log combined
</VirtualHost>
VHOST

# 5. Дозвіл на директорію в apache2.conf
if ! grep -q "<Directory ${DOC_ROOT}>" /etc/apache2/apache2.conf; then
  echo "[ІНФО] Додавання дозволів на директорію в apache2.conf..."
  cat <<DIR >> /etc/apache2/apache2.conf
<Directory ${DOC_ROOT}>
  Options Indexes FollowSymLinks
  AllowOverride None
  Require all granted
</Directory>
DIR
fi

# 6. Активація та перезапуск
echo "[ІНФО] Активація сайту та перезапуск Apache..."
a2dissite 000-default.conf
a2ensite custom-site.conf
systemctl restart apache2
systemctl enable apache2

echo "[ІНФО] Ініціалізацію успішно завершено - $(date)"
