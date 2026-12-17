NROREX local server with private Tailscale access

Start: run ./start.sh
Stop: run ./stop.sh

The game server listens only on 100.80.44.27:14445 (Tailscale). The private
MariaDB database listens only on 127.0.0.1:3307. Keep Tailscale connected while
playing. Share this machine with each friend from the Tailscale admin console.
Give friends only the NROREX_Client.zip package; do not share this server folder.
