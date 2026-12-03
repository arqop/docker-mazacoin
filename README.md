# ARQOP MazaCoin image

[![Image build](https://github.com/arqop/docker-mazacoin/actions/workflows/publish.yml/badge.svg)](https://github.com/arqop/docker-mazacoin/actions/workflows/publish.yml)

Packages the official MazaCoin Core v0.16.4 Linux AMD64 release binary. The archive SHA-256 is pinned in the Dockerfile. The daemon runs directly as UID/GID `10001:10001` with home `/home/maza`.

- Upstream source: https://github.com/MazaCoin/maza
- ARQOP source fork: https://github.com/arqop/maza
- Image recipe: https://github.com/arqop/docker-mazacoin
- Image: `ghcr.io/arqop/mazacoin:v0.16.4-arqop1`
- P2P: TCP 12835; RPC 12832 stays private
- Data directory: `/home/maza/.maza`

Upstream v0.16.4 is a bug fix release for Hive mining and activates a consensus rule change at height 4,520,000. Elias was below that height when this image was prepared; upgrade before crossing activation.

## Build on Elias

```sh
docker build --platform linux/amd64 -t ghcr.io/arqop/mazacoin:v0.16.4-arqop1 .
docker run --rm ghcr.io/arqop/mazacoin:v0.16.4-arqop1 -version
```

Pushing tag `v0.16.4` runs the image smoke check and publishes the versioned image and `latest` to GHCR.

## Configuration

Create a private `maza.conf` in the mounted data directory before first startup. Replace the RPC password placeholder in `maza.conf.example`. Keep RPC unpublished and bind it to loopback unless another trusted Compose service needs RPC access.

## Existing data

Stop the current daemon cleanly before copying the complete datadir, including `wallet.dat`, block data, chainstate, indexes, config, and peers. Keep a verified rollback backup and set the copied files to UID/GID 10001. The current Elias wallet has a nonzero MAZA balance; preserve its wallet and config.

The Docker recipe is MIT licensed. The upstream license notice is in `licenses/upstream-COPYING`.

## RPC credentials and access

The daemon reads unique `MAZACOIN_RPC_USER` and `MAZACOIN_RPC_PASSWORD` values from the parent `/mnt/disk6/arqop/.env` through read-only Compose secrets. Its entrypoint applies them to `/home/maza/.maza/maza.conf` at startup and keeps that file at mode 0600. RPC is restricted to loopback and the dedicated `10.240.19.0/24` backend network; RPC is not published on the host. P2P remains published on the coin's existing port. To rotate credentials, update those two values in the root `.env` and recreate `mazacoin` with `docker compose up -d mazacoin` from `/mnt/disk6/arqop`; a plain container restart does not refresh Compose secrets.
