# Dave Kubernetes Deployment


## Schnellstart (Vor der präsi)

### 1. Docker Images erstellen

```bash
# Vom Projekt-Root
./k8s/build-images.sh
```

Dies erstellt:
- `dave-rest-api:latest`
- `dave-grpc-server:latest`
- `dave-workers:latest`
- `example-service:latest`

### 2. Images in den Cluster laden



**Für minikube:**

```bash
# Vom Projekt-Root
minikube start
```

```bash
# Vom Projekt-Root
./k8s/load-images.sh
```

```bash
minikube image load dave-rest-api:latest
minikube image load dave-grpc-server:latest
minikube image load dave-workers:latest
minikube image load example-service:latest
```

## Ab Hier Präsi:

### 3. Bereitstellung

```bash
./k8s/deploy.sh
```

Oder manuell:
```bash
kubectl apply -f namespace.yaml
kubectl apply -f dave/
kubectl apply -f external-services/
```

### 5. Bereitstellung überprüfen

```bash
# Pods prüfen
kubectl get pods -n dave
kubectl get pods -n external-services

# Services prüfen
kubectl get svc -n dave

# Services prüfen
kubectl get svc -n external-services

# Bereitstellungsfortschritt beobachten
kubectl get pods -n dave -w
```

### 6. Auf Services zugreifen


**Port Forward (für lokale Entwicklung):**
```bash
# REST API
kubectl port-forward -n dave svc/rest-api 8000:8000
```

## Testen

```bash
# Health Check
curl http://localhost:8000/health

# Verfügbare Submitters auflisten
curl http://localhost:8000/service/submitters

# Job an example-service v1 übermitteln
curl -X POST http://localhost:8000/service/submit \
  -H "Content-Type: application/json" \
  -d '{
    "submitter": "example_grpc",
    "config": {},
    "params": {"query": "test"}
  }'

```

## Linkerd Service Mesh Setup

### Schritt 1: Linkerd CLI installieren

  ```bash
  export LINKERD2_VERSION=edge-25.12.3
  curl --proto '=https' --tlsv1.2 -sSfL https://run.linkerd.io/install-edge | sh
  ```

  ```bash
  export PATH=$HOME/.linkerd2/bin:$PATH
  ```

### Schritt 2: Gateway API installieren

- Mehrere Linkerd-Features werden über CRDs (Custom Resource Definitions) vom Gateway API Projekt konfiguriert
- Betrifft: Authorization Policy und Dynamic Request Routing
- In vielen Kubernetes-Clustern bereits vorhanden
- Falls nicht vorhanden, Installation erforderlich:

```bash
  kubectl apply --server-side -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.4.0/standard-install.yaml
```

### Schritt 3: Kubernetes Cluster validieren

- Kubernetes-Cluster können auf viele verschiedene Arten konfiguriert sein
- Vor Installation der Linkerd Control Plane muss die korrekte Konfiguration geprüft werden
- Cluster-Bereitschaft prüfen:
```bash
  linkerd check --pre
```

### Schritt 4: Linkerd auf dem Cluster installieren

- CLI läuft lokal und Cluster ist bereit
- Linkerd auf dem Kubernetes-Cluster installieren:
```bash
  linkerd install --crds | kubectl apply -f -
  linkerd install --set proxyInit.runAsRoot=true | kubectl apply -f -
```
- Installation überprüfen:
```bash
  linkerd check
```
- Linkerd Pods anzeigen:
```bash
  kubectl get pods -n linkerd
```


### Schritt 6: Linkerd Viz Extension installieren

- Linkerd's Core Control Plane ist extrem minimal
- Extensions fügen nicht-kritische, aber nützliche Funktionalität hinzu
- Viz Extension installiert On-Cluster Metric Stack und Dashboard
- Installation:
```bash
  linkerd viz install | kubectl apply -f -
```
- Abschließende Validierung:
```bash
  linkerd check
```
- Dashboard aufrufen:
```bash
  linkerd viz dashboard
```

## Dave Services mit Linkerd meshen

### Services für Service Mesh vorbereiten

- Linkerd Data Plane Proxies zu laufenden Anwendungen hinzufügen
- Kann bei laufender Anwendung ohne Downtime erfolgen (Rolling Deploys)
- Dave Services meshen:
```bash
  kubectl get -n dave deploy -o yaml | linkerd inject - | kubectl apply -f -
  kubectl get -n external-services deploy -o yaml | linkerd inject - | kubectl apply -f -
```

- `linkerd inject` fügt Annotations zur Pod-Spec hinzu

```yaml
apiVersion: v1
kind: Pod
metadata:
  annotations:
    linkerd.io/created-by: linkerd/proxy-injector edge-25.12.3
    linkerd.io/inject: enabled
    linkerd.io/proxy-version: edge-25.12.3
```

- Weist Linkerd an, Proxy in Pods zu injizieren, wenn diese erstellt werden
- Kubernetes führt Rolling Deploy aus und aktualisiert jeden Pod mit Data Plane Proxies

### Data Plane überprüfen

```bash
linkerd check --proxy -n dave
linkerd check --proxy -n external-services
```


#### Canary Deployment

- Neue Version eines Services neben existierender Version bereitstellen
- Deployment mit anderem Namen (z.B. `example-service-v2`)
- Neue Version sollte gleiche API haben, kann aber unterschiedliche Funktionalität zurückgeben
- Beide Versionen müssen deployed und von Linkerd injiziert sein
- TrafficSplit für Dave anwenden:


Install the SMI extension CLI binary by running:

  ```bash
  curl -sL https://linkerd.github.io/linkerd-smi/install | sh
  linkerd smi install | kubectl apply -f -
  ```


  ```bash
  # TrafficSplit-Konfiguration anwenden (60% v1, 40% v2)
  kubectl apply -n external-services -f k8s/linkerd/trafficsplit.yaml

  # Traffic Split Status prüfen
  kubectl get trafficsplit -n external-services

  # Details anzeigen
  kubectl describe trafficsplit example-service-split -n external-services
  ```
- TrafficSplit-Konfiguration (k8s/linkerd/trafficsplit.yaml):
  ```yaml
  apiVersion: split.smi-spec.io/v1alpha1
  kind: TrafficSplit
  metadata:
    name: example-service-split
    namespace: external-services
  spec:
    service: example-service
    backends:
    - service: example-service-v1
      weight: 60
    - service: example-service-v2
      weight: 40
  ```

- Traffic wird automatisch nach definierten Gewichten aufgeteilt
- Linkerd Dashboard visualisiert Traffic Split und Requests per Second (RPS):
  ```bash
  linkerd viz dashboard
  ```
- Aufrufender Service ruft `example-service` auf (Apex Service)
- Linkerd routet automatisch zu v1 oder v2 basierend auf Gewichten
- Gewichte anpassen für progressiven Rollout:
  - 90/10: Initiales Canary Testing
  - 70/30: Progressive Validierung
  - 50/50: A/B Testing
  - 100/0: Vollständiger Rollout zu v2


Jetzt noch den richtigen dns namen geben in configmap

```bash
kubectl -n dave apply -f ./k8s/dave/configmap.yaml
```

```yaml
SERVICE_EXAMPLE_GRPC_HOST: "example-service.external-services.svc.cluster.local"

```


```bash
kubectl -n dave rollout restart deployment grpc-server rest-api workers
```


```bash
# REST API
kubectl port-forward -n dave svc/rest-api 8000:8000
```



```bash

# Job an example-service mit cannery deployment übermitteln
curl -X POST http://localhost:8000/service/submit \
  -H "Content-Type: application/json" \
  -d '{
    "submitter": "example_grpc",
    "config": {},
    "params": {"query": "test"}
  }'

```
