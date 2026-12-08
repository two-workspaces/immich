# Immich machine learning (smart search, face recognition, OCR), the official CPU image
# pinned to the same release as the server. The wrapper caps its threads for Railway and
# idles with a message instead of being OOM-killed in a loop when the service has too
# little memory; the server then treats machine learning as unavailable and keeps working.
FROM ghcr.io/immich-app/immich-machine-learning:v3.4.2

COPY --chmod=0755 railway-ml.sh /usr/src/railway-ml.sh

# Models download from Hugging Face on first use into the /cache volume and unload after
# MACHINE_LEARNING_MODEL_TTL seconds idle, so memory falls back between jobs.
ENV MACHINE_LEARNING_MODEL_TTL=300 \
	MACHINE_LEARNING_REQUEST_THREADS=2 \
	MACHINE_LEARNING_MODEL_INTER_OP_THREADS=1 \
	MACHINE_LEARNING_MODEL_INTRA_OP_THREADS=2 \
	OMP_NUM_THREADS=2 \
	NO_COLOR=true

ENTRYPOINT ["tini", "--"]
CMD ["/usr/src/railway-ml.sh"]
