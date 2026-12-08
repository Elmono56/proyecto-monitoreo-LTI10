# Comandos y direcciones para probar el proyecto

Reemplace `IP_EC2` por la IP pública. Para consultarla desde la EC2: `curl -s ifconfig.me`.

## Direcciones

| Servicio | URL |
|---|---|
| Sitio web (HAProxy) | `http://IP_EC2` |
| Estadísticas HAProxy | `http://IP_EC2:8404/stats` |
| Métricas HAProxy | `http://IP_EC2:8404/metrics` |
| Prometheus | `http://IP_EC2:9090` |
| Targets de Prometheus | `http://IP_EC2:9090/targets` |
| Grafana | `http://IP_EC2:3000` |
| Estado de Grafana | `http://IP_EC2:3000/api/health` |

Servicios internos, accesibles solo dentro de la red `webnet`: `web1:80`, `web2:80`, `mariadb:3306`, `node-exporter:9100`, `cadvisor:8080`, `mysqld-exporter:9104`, `monitoreo_blackbox:9115`.

## Encender, apagar y estado

```bash
./scripts/start.sh
./scripts/stop.sh
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
docker restart haproxy
```

## Recursos

```bash
free -h
df -h /
docker stats --no-stream
docker system df
```

## Sitio y balanceo

```bash
curl http://localhost
for i in $(seq 1 10); do curl -s http://localhost | grep -o "SERVER_ADDR: [0-9.]*"; done
curl -s -o /dev/null -w "HTTP %{http_code} - %{time_total}s\n" http://localhost
```

## Base de datos

```bash
docker exec -it mariadb mariadb -uusuario -ppassword mi_base_de_datos
docker exec mariadb mariadb -uusuario -ppassword mi_base_de_datos -e "SELECT * FROM usuarios;"
docker exec mariadb mariadb -uroot -prootpassword -e "SELECT user,host FROM mysql.user;"
```

Si cambió las claves en `proyecto/.env`, use esas en lugar de las de ejemplo.

## HAProxy

```bash
curl -s http://localhost:8404/metrics | grep haproxy_server_status
curl -s http://localhost:8404/metrics | grep 'haproxy_frontend_http_requests_total{proxy="http_front"}'
```

## Servicios internos

```bash
alias netcurl='docker run --rm --network webnet curlimages/curl -s'
netcurl http://web1
netcurl http://web2
netcurl http://node-exporter:9100/metrics | grep node_load1
netcurl http://cadvisor:8080/metrics | grep -m3 container_memory_usage_bytes
netcurl http://mysqld-exporter:9104/metrics | grep "^mysql_up"
netcurl "http://monitoreo_blackbox:9115/probe?target=http://haproxy&module=http_2xx" | grep probe_success
```

## Prometheus

```bash
curl -s 'http://localhost:9090/api/v1/query?query=up' | grep -o '"job":"[^"]*"\|"value":\[[^]]*\]'
docker exec prometheus promtool check config /etc/prometheus/prometheus.yml
```

| Consulta (pestaña Graph) | Qué muestra |
|---|---|
| `up` | Estado de cada target |
| `probe_success` | Si responde cada sitio |
| `probe_duration_seconds` | Tiempo de respuesta |
| `sum by (server)(rate(haproxy_server_http_responses_total{proxy="http_back"}[1m]))` | Peticiones/s en web1 y web2 |
| `mysql_global_status_threads_connected` | Conexiones a MariaDB |
| `100 * (1 - avg(rate(node_cpu_seconds_total{mode="idle"}[1m])))` | % de CPU |
| `100 * (1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)` | % de RAM |
| `sum by (name)(container_memory_usage_bytes{name=~".+"})` | Memoria por contenedor |

## Pruebas de caída

```bash
./scripts/generar-trafico.sh http://localhost 120 &

docker stop web2;    sleep 30; docker start web2      # el tráfico pasa a web1
docker stop mariadb; sleep 30; docker start mariadb   # MariaDB CAÍDO
docker stop haproxy; sleep 30; docker start haproxy   # sitio CAÍDO
```

## Logs

```bash
docker logs -f haproxy
docker logs --tail 50 mariadb
docker logs --tail 50 prometheus
docker logs --tail 50 grafana
docker logs --tail 50 cadvisor
docker logs --tail 50 mysqld-exporter
```

## Limpieza

```bash
docker system prune -f                        # imágenes y caché sin uso
cd monitoreo && docker compose down -v        # borra los datos de Prometheus y Grafana
cd ../proyecto && docker compose down -v      # borra la base de datos
```
