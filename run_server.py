import os, sys, pathlib

HERE = pathlib.Path(__file__).resolve().parent
os.chdir(HERE)
sys.path.insert(0, str(HERE))
# pythonw has no console; uvicorn logging crashes without a stream
log = open(HERE / "server.log", "a", buffering=1, encoding="utf-8")
sys.stdout = sys.stderr = log

import uvicorn
from dotenv import load_dotenv

load_dotenv(HERE / ".env")

uvicorn.run("server:app", host="127.0.0.1", port=int(os.getenv("PORT", "8765")))
