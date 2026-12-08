# Instalación en AWS EC2 desde cero (Debian, t3.micro)

## 1. Crear la instancia

En la consola de AWS, vaya a **EC2 → Launch instance**.

| Campo | Valor |
|---|---|
| Name | `proyecto-monitoreo` |
| AMI | **Debian 13** (o 12), 64-bit x86 |
| Instance type | **t3.micro** |
| Key pair | Una existente, o una nueva de tipo **RSA** y formato **.pem** |
| Storage | **20 GB gp3** |

**Security group (reglas de entrada):**

| Tipo | Puerto | Origen |
|---|---|---|
| SSH | 22 | My IP |
| HTTP | 80 | Anywhere (0.0.0.0/0) |
| Custom TCP | 3000 | My IP (Grafana) |
| Custom TCP | 9090 | My IP (Prometheus) |
| Custom TCP | 8404 | My IP (estadísticas HAProxy) |

**Advanced details:**
- **Termination protection:** Enable.
- **User data:** pegue el contenido de [`scripts/user-data.sh`](../scripts/user-data.sh).

Lance la instancia y copie la **Public IPv4 address** (`IP_EC2`).

## 2. Conectarse (macOS / Linux)

```bash
chmod 400 proyecto.pem
ssh -i proyecto.pem admin@IP_EC2
```

Si aparece *host key changed*: `ssh-keygen -R IP_EC2`.

## 3. Verificar la preparación (unos 5 minutos)

```bash
ls ~/LISTO
docker --version && docker compose version && free -h
```

- Si `LISTO` no existe, revise el avance con `sudo tail -f /var/log/cloud-init-output.log`.
- Si `docker` da *permission denied*, salga con `exit` y vuelva a entrar.
- Si el user data no corrió, ejecute los comandos de `scripts/user-data.sh` a mano anteponiendo `sudo`, o bien `sudo bash user-data.sh`.

## 4. Descargar el proyecto

```bash
git clone https://github.com/USUARIO/REPO.git proyecto-monitoreo
cd proyecto-monitoreo
cp proyecto/.env.example  proyecto/.env
cp monitoreo/.env.example monitoreo/.env
nano monitoreo/.env      # cambie GRAFANA_PASSWORD
```

## 5. Levantar

```bash
./scripts/start.sh
```

Deben quedar 10 contenedores en **Up**: mariadb, web1, web2, haproxy, prometheus, grafana, monitoreo_blackbox, node-exporter, cadvisor y mysqld-exporter.

## 6. Verificar en el navegador

| URL | Resultado esperado |
|---|---|
| `http://IP_EC2` | Página PHP; al recargar, `SERVER_ADDR` alterna entre web1 y web2 |
| `http://IP_EC2:8404/stats` | web1 y web2 en verde |
| `http://IP_EC2:9090/targets` | Todos los jobs en **UP** |
| `http://IP_EC2:3000` | Grafana → Dashboards → **Proyecto** |

## 7. Apagar y encender

- **Apagar:** en la consola de AWS, **Instance state → Stop instance**. Nunca use **Terminate**, porque borra la instancia.
- **Al volver a encender:** la IP pública cambia. Los contenedores se levantan solos (`restart: unless-stopped`); si no, ejecute `./scripts/start.sh`.

## Problemas comunes

| Síntoma | Solución |
|---|---|
| Aparece la pregunta de `sshd_config` durante `apt upgrade` | Elegir **keep the local version currently installed** |
| `Malformed entry ... docker.list` | El comando `echo "deb ..."` se pegó partido. Vuelva a ejecutarlo en una sola línea |
| `network webnet declared as external, but could not be found` | Levante `proyecto` antes que `monitoreo` (`./scripts/start.sh` lo hace) |
| Job `mariadb` en DOWN o `mysql_up 0` | El usuario `exporter` no existe o la clave no coincide entre los dos `.env`. Ejecute `cd proyecto && docker compose down -v && docker compose up -d` |
| Contenedores que se reinician solos | Falta swap (`free -h`) |
| No abre :3000 o :9090 | Su IP cambió. Actualice **My IP** en el Security Group |
