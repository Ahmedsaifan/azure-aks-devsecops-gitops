from flask import Flask, Response, jsonify, request
from prometheus_client import CONTENT_TYPE_LATEST, Counter, generate_latest

app = Flask(__name__)
HTTP_REQUESTS = Counter(
    "http_requests_total", "Total HTTP requests served by the API", ["method", "path", "status"]
)


@app.after_request
def count_request(response):
    if request.path != "/metrics":
        HTTP_REQUESTS.labels(request.method, request.path, response.status_code).inc()
    return response


@app.get("/health")
def health():
    return jsonify(status="ok")


@app.get("/metrics")
def metrics():
    return Response(generate_latest(), content_type=CONTENT_TYPE_LATEST)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
