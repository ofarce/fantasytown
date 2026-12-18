#!/usr/bin/env python3
"""Kanban du projet : petit serveur local (bibliothèque standard seulement).

Sert kanban/index.html et enregistre les cartes dans kanban/kanban.json,
fichier versionné dans git : commit + push sur un PC, pull sur l'autre.

    python3 kanban/serveur.py            # http://localhost:8765
    python3 kanban/serveur.py --port=9000 --sans-navigateur
    python3 kanban/serveur.py --installer       # démarrage automatique à l'ouverture de session (une fois par PC)
    python3 kanban/serveur.py --desinstaller
"""
import json
import os
import subprocess
import sys
import threading
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

ICI = os.path.dirname(os.path.abspath(__file__))
DONNEES = os.path.join(ICI, "kanban.json")
PAGE = os.path.join(ICI, "index.html")
DEPOT = os.path.dirname(ICI)
VERROU = threading.Lock()

VIDE = {
    "colonnes": [
        {"id": "idees", "titre": "Idées"},
        {"id": "a_faire", "titre": "À faire"},
        {"id": "en_cours", "titre": "En cours"},
        {"id": "fait", "titre": "Fait"},
    ],
    "cartes": [],
}


def lire():
    if not os.path.exists(DONNEES):
        return VIDE
    with open(DONNEES, encoding="utf-8") as f:
        return json.load(f)


def ecrire(data):
    # Écriture stable (clés triées, une carte par bloc) pour des diffs git lisibles.
    texte = json.dumps(data, ensure_ascii=False, indent=2, sort_keys=True) + "\n"
    tmp = DONNEES + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(texte)
    os.replace(tmp, DONNEES)


def git(*args):
    r = subprocess.run(["git", *args], cwd=DEPOT, capture_output=True, text=True)
    return r.returncode, (r.stdout + r.stderr).strip()


class Gestion(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _envoi(self, code, corps, type_="application/json; charset=utf-8"):
        b = corps.encode("utf-8") if isinstance(corps, str) else corps
        self.send_response(code)
        self.send_header("Content-Type", type_)
        self.send_header("Content-Length", str(len(b)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(b)

    def _json(self, code, obj):
        self._envoi(code, json.dumps(obj, ensure_ascii=False))

    def do_GET(self):
        if self.path in ("/", "/index.html"):
            with open(PAGE, "rb") as f:
                self._envoi(200, f.read(), "text/html; charset=utf-8")
        elif self.path == "/aller.js":
            port = self.server.server_address[1]
            self._envoi(200, f'location.replace("http://localhost:{port}/");', "text/javascript; charset=utf-8")
        elif self.path == "/api/kanban":
            with VERROU:
                self._json(200, lire())
        elif self.path == "/api/git":
            code, sortie = git("status", "--porcelain", "--", "kanban/kanban.json")
            self._json(200, {"modifie": bool(sortie) if code == 0 else None})
        else:
            self._envoi(404, "introuvable", "text/plain; charset=utf-8")

    def do_POST(self):
        n = int(self.headers.get("Content-Length", 0))
        corps = self.rfile.read(n).decode("utf-8") if n else ""
        if self.path == "/api/kanban":
            try:
                data = json.loads(corps)
                assert isinstance(data.get("colonnes"), list)
                assert isinstance(data.get("cartes"), list)
            except Exception:
                self._json(400, {"erreur": "données invalides"})
                return
            with VERROU:
                ecrire(data)
            self._json(200, {"ok": True})
        elif self.path == "/api/commit":
            # Commit du seul fichier du kanban (n'embarque pas le reste du travail en cours).
            msg = (json.loads(corps or "{}").get("message") or "Kanban : mise à jour").strip()
            git("add", "--", "kanban/kanban.json")
            code, sortie = git("commit", "-m", msg, "--", "kanban/kanban.json")
            self._json(200, {"ok": code == 0, "sortie": sortie})
        else:
            self._envoi(404, "introuvable", "text/plain; charset=utf-8")


SERVICE = "kanban-grotte.service"


def unite():
    return os.path.join(os.path.expanduser("~/.config/systemd/user"), SERVICE)


def installer(port):
    # Service systemd de l'utilisateur : le serveur tourne dès l'ouverture de session.
    os.makedirs(os.path.dirname(unite()), exist_ok=True)
    with open(unite(), "w", encoding="utf-8") as f:
        f.write(
            "[Unit]\nDescription=Kanban de La Grotte Rentable (http://localhost:%d)\n\n"
            "[Service]\nExecStart=\"%s\" \"%s\" --port=%d --sans-navigateur\nRestart=on-failure\n\n"
            "[Install]\nWantedBy=default.target\n"
            % (port, sys.executable, os.path.abspath(__file__), port)
        )
    subprocess.run(["systemctl", "--user", "reset-failed", SERVICE], capture_output=True)
    for args in (["daemon-reload"], ["enable", "--now", SERVICE], ["restart", SERVICE]):
        subprocess.run(["systemctl", "--user", *args], check=True)
    print(f"Kanban installé : http://localhost:{port}/ démarre tout seul à chaque session.")


def desinstaller():
    subprocess.run(["systemctl", "--user", "disable", "--now", SERVICE])
    if os.path.exists(unite()):
        os.remove(unite())
    subprocess.run(["systemctl", "--user", "daemon-reload"])
    print("Démarrage automatique du kanban retiré.")


def main():
    port = 8765
    ouvrir = True
    for a in sys.argv[1:]:
        if a.startswith("--port="):
            port = int(a.split("=", 1)[1])
        elif a == "--sans-navigateur":
            ouvrir = False
    if "--installer" in sys.argv:
        installer(port)
        return
    if "--desinstaller" in sys.argv:
        desinstaller()
        return
    if not os.path.exists(DONNEES):
        ecrire(VIDE)
    srv = ThreadingHTTPServer(("127.0.0.1", port), Gestion)
    url = f"http://localhost:{port}/"
    print(f"Kanban : {url}  (Ctrl+C pour arrêter)")
    if ouvrir:
        threading.Timer(0.3, lambda: webbrowser.open(url)).start()
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
