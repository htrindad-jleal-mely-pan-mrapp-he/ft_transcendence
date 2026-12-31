#!/bin/bash

set -eu
echo "creating a temporary environment file"
cp .env.example .env.tmp
echo "creating secrets"
sed -i "s/MARIADB_PASSWORD=/&$(openssl rand -hex 32)/" .env.tmp
sed -i "s/MARIADB_ROOT_PASSWORD=/&$(openssl rand -hex 32)/" .env.tmp
sed -i "s/SECRET_KEY=/&$(openssl rand -hex 32)/" .env.tmp
echo "changing the permissions of the file"
chmod 600 .env.tmp
echo "changing the name of the file to '.env'"
mv .env.tmp .env
