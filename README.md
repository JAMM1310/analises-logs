# Analisador de Logs

Aplicação Ruby on Rails para análise de logs com:

- upload persistente do ficheiro por sessão
- pesquisa com expressões regulares
- paginação de resultados
- exportação de todas as coincidências

## Produção com Docker

O projeto já inclui os ficheiros necessários para build e execução em produção:

- `Dockerfile`
- `.dockerignore`
- `bin/docker-entrypoint`
- `bin/prod-up`
- `bin/prod-up.ps1`
- `docker-compose.production.yml`
- `.env.docker`
- `.env.docker.example`

### Arranque rápido com um único comando

Se `config/master.key` já estiver presente no projeto, pode iniciar tudo automaticamente com:

```bash
./bin/prod-up
```

No Windows / PowerShell:

```powershell
.\bin\prod-up.ps1
```

Os scripts fazem automaticamente:

- leitura de `config/master.key`
- uso de `.env.docker`
- build da imagem
- arranque em produção com Docker Compose

### 1. Preparar variáveis

Crie um ficheiro `.env.docker` a partir do exemplo:

```bash
cp .env.docker.example .env.docker
```

Defina pelo menos:

```bash
RAILS_MASTER_KEY=coloque_aqui_a_chave_de_config/master.key
APP_PORT=8080
SOLID_QUEUE_IN_PUMA=1
```

### 2. Build da imagem

```bash
docker compose --env-file .env.docker -f docker-compose.production.yml build
```

### 3. Arrancar em produção

```bash
docker compose --env-file .env.docker -f docker-compose.production.yml up -d
```

A aplicação ficará disponível em:

```bash
http://localhost:8080
```

### 4. Parar os serviços

```bash
docker compose --env-file .env.docker -f docker-compose.production.yml down
```

### 5. Persistência

Os ficheiros SQLite de produção ficam persistidos no volume Docker:

```bash
rails_storage
```

Esse volume mantém:

- base de dados principal
- cache
- queue
- cable

### 6. Healthcheck

O container usa o endpoint Rails:

```bash
/up
```

para healthcheck de produção.

## Build manual sem Compose

```bash
docker build -t analisador-de-logs:production .
docker run --rm -p 8080:80 \
  -e RAILS_MASTER_KEY=coloque_aqui_a_chave \
  -e RAILS_ENV=production \
  -v analisador_logs_storage:/rails/storage \
  analisador-de-logs:production
```
