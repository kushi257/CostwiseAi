FROM ollama/ollama:latest

ENV OLLAMA_HOST=0.0.0.0:11434
ENV OLLAMA_KEEP_ALIVE=10m
EXPOSE 11434

COPY deploy/ollama/start-ollama.sh /start-ollama.sh
RUN chmod +x /start-ollama.sh

CMD ["/bin/sh", "/start-ollama.sh"]
