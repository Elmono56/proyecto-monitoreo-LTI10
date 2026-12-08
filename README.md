# Aplicación web balanceada con monitoreo (Prometheus + Grafana)

Aplicación PHP con dos servidores Apache detrás de un balanceador HAProxy y una base de datos MariaDB, todo en Docker, con un stack de monitoreo que muestra en Grafana el estado de los servicios, el tráfico, los tiempos de respuesta y los recursos del servidor y de cada contenedor.

Probado para desplegarse en **AWS EC2 (Debian 12/13, t3.micro)**.

## Arquitectura

```mermaid
flowchart LR
    U[Usuario] -->|:80| H[HAProxy]
    H --> W1[web1<br/>Apache + PHP]
    H --> W2[web2<br/>Apache + PHP]
    W1 --> DB[(MariaDB)]
    W2 --> DB

    subgraph Monitoreo
      P[Prometheus :9090] --> G[Grafana :3000]
      BB[Blackbox exporter]
      NE[Node exporter]
      CA[cAdvisor]
      ME[mysqld-exporter]
    end

    P -. :8404/metrics .-> H
    P --> BB -. sondas HTTP .-> H & W1 & W2
    P --> NE
    P --> CA
    P --> ME -.-> DB
```

Los dos stacks comparten la red Docker `webnet`, que la crea el stack `proyecto`.

| Componente | Qué mide |
|---|---|
| **HAProxy** (exportador integrado) | Peticiones por servidor, códigos HTTP, estado de web1/web2 |
| **Blackbox exporter** | Si cada sitio responde y en cuánto tiempo |
| **Node exporter** | CPU, RAM, disco y red de la EC2 |
| **cAdvisor** | CPU y memoria de cada contenedor |
| **mysqld-exporter** | Disponibilidad, conexiones y consultas de MariaDB |

## Estructura

```
.
├── proyecto/                 # Aplicación
│   ├── docker-compose.yml
│   ├── .env.example
│   ├── init-db.sql           # Tablas y datos de ejemplo
│   ├── init-exporter.sh      # Usuario de solo lectura para métricas
│   ├── haproxy/haproxy.cfg
│   ├── web1/  web2/          # Dockerfile + index.php
├── monitoreo/                # Prometheus, Grafana y exportadores
│   ├── docker-compose.yml
│   ├── .env.example
│   ├── prometheus.yml
│   └── grafana/
│       ├── provisioning/     # Datasource y carga automática del dashboard
│       └── dashboards/proyecto.json
├── scripts/
│   ├── user-data.sh          # Prepara la EC2 (swap + Docker)
│   ├── start.sh / stop.sh    # Levantar / detener todo
│   └── generar-trafico.sh    # Carga de prueba
└── docs/
    ├── instalacion-ec2.md    # Paso a paso desde cero en AWS
    └── comandos.md           # Comandos y URLs para probar todo
```

## Inicio rápido

Requisitos: Docker y Docker Compose. Para crear la EC2 desde cero, vea [docs/instalacion-ec2.md](docs/instalacion-ec2.md).

```bash
git clone https://github.com/USUARIO/REPO.git
cd REPO

# Claves (opcional: si no existen se usan los valores por defecto)
cp proyecto/.env.example  proyecto/.env
cp monitoreo/.env.example monitoreo/.env
nano proyecto/.env monitoreo/.env

./scripts/start.sh
```

## Accesos

| Servicio | URL | Credenciales |
|---|---|---|
| Sitio web | `http://IP` | — |
| Estadísticas HAProxy | `http://IP:8404/stats` | — |
| Prometheus | `http://IP:9090/targets` | — |
| Grafana | `http://IP:3000` | Las de `monitoreo/.env` (por defecto `admin` / `Cambiar123!`) |

En Grafana, el tablero está en **Dashboards → Proyecto → Proyecto – Monitoreo web**.

## Probar

```bash
./scripts/generar-trafico.sh http://localhost 120 &   # tráfico durante 2 minutos
docker stop web2      # en Grafana web2 pasa a CAÍDO y el tráfico se va a web1
docker start web2
```

Más pruebas en [docs/comandos.md](docs/comandos.md).

## Notas

- Las claves de `.env` no se suben al repositorio (`.gitignore`). Si cambia `EXPORTER_PASSWORD`, use el mismo valor en `proyecto/.env` y `monitoreo/.env`.
- `init-db.sql` e `init-exporter.sh` se ejecutan solo la primera vez que se crea el volumen de MariaDB. Para volver a ejecutarlos: `cd proyecto && docker compose down -v`, lo que borra los datos.
- En una t3.micro (1 GB de RAM) se necesita swap: `scripts/user-data.sh` crea 2 GB.
- Los puertos 3000, 9090 y 8404 deben abrirse en el Security Group solo para su IP.
