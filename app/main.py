import hashlib
import os
from pathlib import Path

from flask import Flask, jsonify

app = Flask(__name__)

CSI_MOUNT_PATH = Path("/mnt/secrets")


def _hash(value: str) -> str:
    """Return a short SHA-256 hash — proves the secret was read without exposing it."""
    return "sha256:" + hashlib.sha256(value.encode()).hexdigest()[:16]


def _read_csi_secret(name: str) -> dict:
    """Read a secret from the CSI volume mount."""
    secret_file = CSI_MOUNT_PATH / name
    if secret_file.exists():
        return {"present": True, "hash": _hash(secret_file.read_text().strip())}
    return {"present": False, "hash": None}


@app.route("/health")
def health():
    return jsonify({"status": "ok", "version": os.environ.get("APP_VERSION", "1.0.0")})


@app.route("/")
def index():
    return jsonify({
        "service": "Secrets Management Platform Demo",
        "endpoints": {
            "/health": "Liveness and readiness probe",
            "/secrets": "Verify both ESO and CSI secret consumption methods",
        },
    })


@app.route("/secrets")
def secrets():
    """
    Demonstrates both secret consumption patterns.
    Returns secret presence and hash — never the raw value.
    """

    # --- Method 1: ESO-synced K8s Secret (injected as environment variables) ---
    eso_result = {
        "method": "External Secrets Operator → Kubernetes Secret → env var",
        "db_password": {
            "present": bool(os.environ.get("db-password")),
            "hash": _hash(os.environ["db-password"]) if os.environ.get("db-password") else None,
        },
        "api_key": {
            "present": bool(os.environ.get("api-key")),
            "hash": _hash(os.environ["api-key"]) if os.environ.get("api-key") else None,
        },
    }

    # --- Method 2: CSI Secret Store Driver (mounted as files) ---
    csi_result = {
        "method": "CSI Secret Store Driver → volume mount → file at /mnt/secrets/",
        "db_password": _read_csi_secret("db-password"),
        "app_config": _read_csi_secret("app-config"),
        "mount_path": str(CSI_MOUNT_PATH),
        "files_present": [f.name for f in CSI_MOUNT_PATH.iterdir()] if CSI_MOUNT_PATH.exists() else [],
    }

    # Rotation check: both methods should reflect the same db-password value
    eso_hash = eso_result["db_password"]["hash"]
    csi_hash = csi_result["db_password"]["hash"]
    rotation_in_sync = eso_hash == csi_hash if (eso_hash and csi_hash) else None

    return jsonify({
        "eso": eso_result,
        "csi": csi_result,
        "rotation_sync": {
            "in_sync": rotation_in_sync,
            "note": "After rotating db-password in Key Vault, ESO updates within 1m, CSI within 2m",
        },
    })


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
