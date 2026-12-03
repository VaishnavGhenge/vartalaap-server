# Deploying `vartalaap-server` on a single GCP Compute Engine VM

Runs `vartalaap-server`, `postgres:17-alpine`, and `caddy:2-alpine` (auto Let's Encrypt HTTPS + WSS) on one VM.
Fits in GCP's Always Free `e2-micro` tier (`us-west1`, `us-central1`, or `us-east1`, 30 GB standard disk) or `e2-small` (~$10/mo).

## 1. Create the VM + Firewall (run locally with `gcloud`)

```bash
gcloud compute instances create vartalaap-api \
  --zone=us-central1-a \
  --machine-type=e2-micro \
  --boot-disk-size=30GB \
  --boot-disk-type=pd-standard \
  --image-family=debian-12 \
  --image-project=debian-cloud \
  --tags=http-server,https-server

gcloud compute firewall-rules create allow-vartalaap-web \
  --allow=tcp:80,tcp:443,udp:443 \
  --target-tags=http-server,https-server
```

Point an `A` DNS record for your API domain (e.g. `api.yourdomain.com`) to the VM's external IP.

## 2. Bootstrap the VM (once)

```bash
gcloud compute ssh vartalaap-api --zone=us-central1-a
git clone <your-vartalaap-server-repo-url> ~/vartalaap-server
cd ~/vartalaap-server/deploy/gcp
bash setup-vm.sh
# Log out and SSH back in so your user has docker group access.
```

## 3. Configure `.env.prod`

Create `~/vartalaap-server/deploy/gcp/.env.prod`:

```env
API_DOMAIN=api.yourdomain.com
POSTGRES_USER=sessionly
POSTGRES_PASSWORD=<strong-random-password>
POSTGRES_DB=sessionly

ALLOWED_ORIGINS=https://your-frontend.vercel.app
PUBLIC_APP_URL=https://your-frontend.vercel.app
JWT_SECRET=<32+-byte-random-secret>
SECURE_COOKIE=true

CF_TURN_KEY_ID=<cloudflare-turn-key-id>
CF_TURN_API_TOKEN=<cloudflare-turn-api-token>
CF_CALLS_APP_ID=<cloudflare-realtime-app-id>
CF_CALLS_APP_TOKEN=<cloudflare-realtime-app-token>
```

## 4. Start / Update

```bash
cd ~/vartalaap-server/deploy/gcp
docker compose -f docker-compose.prod.yml --env-file .env.prod up -d --build
```

Verify TLS + health:

```bash
curl -i https://api.yourdomain.com/healthz
```

## 5. Point `vartalaap-client` at the new backend

In Vercel (or `.env.local`), set:
- `NEXT_PUBLIC_SERVER_DOMAIN=api.yourdomain.com`
- `NEXT_PUBLIC_SERVER_SECURE=true`
