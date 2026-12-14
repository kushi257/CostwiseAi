# HR Reimbursement Assistant

## Run on Windows

1. Install Python 3.11 and Ollama on the computer.
2. In PowerShell, open the extracted `codered2` folder and install the Python packages:

   ```powershell
   py -3.11 -m venv .venv
   .\.venv\Scripts\python.exe -m pip install -r requirements.txt
   ```

3. Start Ollama and download the configured chat model:

   ```powershell
   ollama pull qwen2.5:3b
   ```

   The policy embedding and reranking models are downloaded automatically on first startup if they are not already cached.

4. Start the app:

   ```powershell
   .\.venv\Scripts\python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8001
   ```

5. Open <http://127.0.0.1:8001/>.

The archive includes the current `data/assistant.sqlite3`, including its conversation history and expected benchmark tables, plus the policy search index and latest evaluation report. Review the conversation history before sharing the archive. `.env` secrets and the local Python virtual environment are not included. The app can rebuild the policy index and download model caches as needed.


## Deploy on Render with Ollama (two services)

This project keeps its existing FastAPI routes and static UI. Ollama runs as a separate **private Docker service**; the FastAPI service calls it over Render's private network. The model is not run inside the FastAPI web process.

### 1. Push the project to GitHub

Push the contents of this `codered2` folder to the repository root. Do not commit `.env`, local virtual environments, or personal conversation data. The existing `.gitignore` excludes the local SQLite database and Chroma index.

### 2. Create the private Ollama service

In Render, create a **Private Service** from the same GitHub repository:

- Runtime: Docker
- Dockerfile path: `deploy/ollama/Dockerfile`
- Region: choose the same region as the FastAPI service
- Instance: paid instance with at least 4 GB RAM recommended for the configured 3B model; more memory may be needed under load
- Environment variables: `OLLAMA_MODEL=qwen2.5:3b`
- Persistent disk: mount path `/root/.ollama`; choose enough storage for the model (at least 5 GB is a practical starting point)

The container starts `ollama serve`, downloads `qwen2.5:3b` on first start, and keeps model files on the persistent disk. The first startup can take several minutes. Do not expose the Ollama service as a public web service.

After it starts, open the Ollama service's **Connect** panel in Render and copy its **Internal Hostname** / private address. Use the exact address Render displays; it normally includes the service hostname and port `11434`.

### 3. Create the FastAPI web service

Create a **Web Service** from the same repository, in the same region:

- Runtime: Python 3
- Python version: 3.11 (if the setting is available)
- Build command: `pip install -r requirements.txt`
- Start command: `uvicorn app.main:app --host 0.0.0.0 --port $PORT`
- Health check path: `/health`
- Attach a persistent disk mounted at `/var/data` (paid service required)

Set these environment variables on the FastAPI service:

- `DATA_DIR=/var/data`
- `OLLAMA_BASE_URL=http://<OLLAMA_INTERNAL_HOSTNAME>:11434` (replace the placeholder with the exact internal hostname from Render; do not include angle brackets)

If Render gives you an internal address that already includes `:11434`, use that exact address and do not append the port a second time.

### 4. Deploy and verify

Deploy the Ollama private service first and wait for its logs to show `Ollama is ready.` Then deploy the FastAPI web service. Open the public `onrender.com` URL and test the dashboard, create-conversation flow, policy answers, follow-up questions, and pipeline selector. Also open `/health` and confirm `llm_provider` is `ollama`.

### Persistent data and limitations

- `DATA_DIR=/var/data` stores the SQLite database, Chroma index, and FastEmbed model cache on the app service's persistent disk.
- Ollama model layers are stored separately on the Ollama service's `/root/.ollama` disk.
- Render disks are service-local; do not try to share one disk between the app and Ollama services.
- A persistent disk prevents zero-downtime deploys for that service and limits it to one instance. Back up important data.
- The configured `qwen2.5:3b` model uses CPU unless the hosting environment provides GPU support. Expect slower responses than a local GPU or a dedicated inference host.
- The dashboard's benchmark/cost figures are configured demo estimates; they are not proof of measured Render/Ollama production costs or latency.

### Local development remains unchanged

On your Windows computer, leave `OLLAMA_BASE_URL` unset or set it to `http://127.0.0.1:11434`, start Ollama, and run the app using the original README instructions. The frontend files are not modified by this deployment setup.
