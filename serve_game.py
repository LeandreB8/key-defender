#!/usr/bin/env python3
"""
Serveur web local pour KeyDefender (Godot 4 HTML5 / WebAssembly).
Permet de jouer en local sur PC et depuis n'importe quel smartphone/tablette sur le même réseau Wi-Fi.
"""

import http.server
import os
import socket
import sys
import threading
import time
import webbrowser

PORT = 8000

def get_local_ip() -> str:
    """Récupère l'adresse IP locale sur le réseau Wi-Fi / Ethernet."""
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(('8.8.8.8', 80))
        ip = s.getsockname()[0]
    except Exception:
        ip = '127.0.0.1'
    finally:
        s.close()
    return ip

def find_web_dir() -> str:
    """Trouve le dossier contenant index.html."""
    current_dir = os.path.dirname(os.path.abspath(__file__))
    candidates = [
        os.path.join(current_dir, "build", "web"),
        current_dir,
        os.path.join(current_dir, "web"),
    ]
    for c in candidates:
        if os.path.isfile(os.path.join(c, "index.html")):
            return c
    return current_dir

class GodotHTTPRequestHandler(http.server.SimpleHTTPRequestHandler):
    """Handler HTTP personnalisé avec les en-têtes de sécurité et MIME types pour Godot 4."""

    extensions_map = {
        **http.server.SimpleHTTPRequestHandler.extensions_map,
        '.wasm': 'application/wasm',
        '.pck': 'application/octet-stream',
        '.js': 'application/javascript',
    }

    def end_headers(self):
        # En-têtes d'isolation requis pour le bon fonctionnement de WebAssembly / Godot 4
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        self.send_header("Cache-Control", "no-cache, no-store, must-revalidate")
        super().end_headers()

    def log_message(self, format, *args):
        # Affichage plus discret des requêtes
        pass

def main():
    web_dir = find_web_dir()
    if not os.path.isfile(os.path.join(web_dir, "index.html")):
        print(f"\033[91m[Erreur] Impossible de trouver 'index.html' dans {web_dir}\033[0m")
        print("Veuillez d'abord exporter le jeu Web dans 'build/web/'.")
        sys.exit(1)

    os.chdir(web_dir)

    # Trouver un port disponible
    port = PORT
    server = None
    for attempt_port in [port, 8080, 8888, 0]:
        try:
            server = http.server.ThreadingHTTPServer(("0.0.0.0", attempt_port), GodotHTTPRequestHandler)
            port = server.server_port
            break
        except OSError:
            continue

    if not server:
        print("\033[91m[Erreur] Impossible d'ouvrir un port réseau.\033[0m")
        sys.exit(1)

    local_ip = get_local_ip()
    local_url = f"http://localhost:{port}"
    network_url = f"http://{local_ip}:{port}"

    print("=" * 60)
    print("\033[92m🎮 SERVEUR LOCAL KEYDEFENDER LANCÉ AVEC SUCCÈS !\033[0m")
    print("=" * 60)
    print(f"👉 \033[1mSur ce PC :\033[0m               {local_url}")
    print(f"📱 \033[1mSur téléphone / autre PC :\033[0m  {network_url}")
    print("=" * 60)
    print("ℹ️  Pour jouer sur smartphone :")
    print("   1. Connecte ton téléphone au \033[1mMÊME RÉSEAU WI-FI\033[0m que ce PC.")
    print(f"   2. Ouvre Chrome ou Safari et tape l'adresse : \033[94m{network_url}\033[0m")
    print("=" * 60)
    print("💡 Appuie sur \033[93mCtrl + C\033[0m dans ce terminal pour éteindre le serveur.")
    print("=" * 60)

    # Ouvrir automatiquement le navigateur sur le PC après 0.5s
    threading.Thread(target=lambda: (time.sleep(0.5), webbrowser.open(local_url)), daemon=True).start()

    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nArrêt du serveur. À bientôt !")
    finally:
        server.server_close()

if __name__ == "__main__":
    main()
