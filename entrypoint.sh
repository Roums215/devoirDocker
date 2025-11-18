#!/bin/bash

echo "Attente de MySQL... ça mouline"
until php -r "new PDO('mysql:host=$DB_HOST;dbname=$DB_DATABASE', '$DB_USERNAME', '$DB_PASSWORD');" &> /dev/null
do
    echo "MySQL pas encore prêt"
    sleep 2
done

echo "-------MySQL est pret---------"

cd /var/www/html

if [ ! -f "composer.json" ]; then
    echo "ERREUR : composer.json introuvable !"
    exit 1
fi

echo "Installation de Composer..."
if [ ! -d "vendor" ]; then
    composer install --no-interaction --optimize-autoloader
else
    echo "✅ Vendor existe déjà, on skip"
fi

echo "Installation de npm..."
if [ ! -d "node_modules" ]; then
    npm install
else
    echo "node_modules existe déjà on skip dirrect"
fi

echo "Build des assets"
npm run build

echo "Génération de la clé Laravel..."
php artisan key:generate --force

echo "Vérification de la bdddddd"
TABLE_EXISTS=$(php -r "
try {
    \$pdo = new PDO('mysql:host=$DB_HOST;dbname=$DB_DATABASE', '$DB_USERNAME', '$DB_PASSWORD');
    \$result = \$pdo->query('SHOW TABLES LIKE \"users\"');
    echo \$result->rowCount();
} catch (Exception \$e) {
    echo '0';
}
")

if [ "\"$TABLE_EXISTS\"" = "0" ]; then
    echo "Première migration en france"
    php artisan migrate --force
    echo "Seeding de la base de données..."
    php artisan db:seed --force
else
    echo "Tables déjà créées, on passe à autre chosooose"
fi

echo "Configuration des permissions en route"
chown -R www-data:www-data storage bootstrap/cache

echo "Démarrage de PH"
php-fpm
