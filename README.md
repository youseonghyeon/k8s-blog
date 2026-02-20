# 클라우드 네이티브 모니터링 스택 배포 가이드

## 목차

- [전체 초기화](#전체-초기화)
- [전체 스택 배포 순서](#전체-스택-배포-순서)
    - [Step 1. ECK Operator](#step-1-eck-operator)
    - [Step 2. ELK Stack](#step-2-elk-stack)
    - [Step 3. Strimzi Operator](#step-3-strimzi-operator)
    - [Step 4. Kafka](#step-4-kafka)
    - [Step 5. Prometheus + Grafana](#step-5-prometheus--grafana)
    - [배포 완료 기준](#배포-완료-기준)
- [monitoring-stack 단독 배포](#monitoring-stack-단독-배포)
    - [Helm 저장소 추가](#1-helm-저장소-추가)
    - [의존성 다운로드](#2-의존성-다운로드)
    - [설치](#3-설치)
    - [상태 확인](#상태-확인)
    - [업그레이드](#업그레이드)
    - [제거](#제거)

---

## 전체 초기화

기존 스택을 완전히 제거할 때 사용한다.

```bash
helm uninstall monitoring -n monitoring
helm uninstall elk -n elk
helm uninstall kafka -n elk
helm uninstall strimzi-operator -n elk
helm uninstall eck-operator -n elk
kubectl delete namespace elk monitoring
```

---

## 전체 스택 배포 순서

> ⚠️ 각 Step마다 파드가 **Ready** 상태가 된 것을 확인한 후 다음 단계로 진행한다.

---

### Step 1. ECK Operator

```bash
helm install eck-operator elastic/eck-operator -n elk --create-namespace
```

```bash
# Running 될 때까지 대기
kubectl get pod -n elk -w
```

---

### Step 2. ELK Stack

```bash
helm install elk ./elk -n elk --set eckOperator.enabled=false
```

```bash
# 설정 변경 시 upgrade
helm upgrade elk ./elk -n elk --set eckOperator.enabled=false
```

```bash
# ES 3개 1/1, Kibana 1/1 될 때까지 대기
kubectl get pod elasticsearch,kibana,logstash,beat -n elk -w
```

---

### Step 3. Strimzi Operator

```bash
helm install strimzi-operator strimzi/strimzi-kafka-operator -n elk
```

```bash
kubectl get pod -n elk -l name=strimzi-cluster-operator -w
```

---

### Step 4. Kafka

```bash
helm install kafka ./kafka -n elk --set strimziOperator.enabled=false
```

```bash
# Kafka 리소스 확인
kubectl get kafka,kafkatopic -n elk

# Pod 3개 Running 될 때까지 대기
kubectl get pod -n elk -l strimzi.io/cluster=elk-kafka -w
```

---

### Step 5. Prometheus + Grafana

```bash
helm install monitoring ./monitoring -n monitoring --create-namespace
```

```bash
kubectl get pod -n monitoring -w
```

---

### 배포 완료 기준

| Step | 구성 요소 | 정상 상태 |
|------|-----------|-----------|
| 1 | ECK Operator | `1/1 Running` |
| 2 | Elasticsearch × 3, Kibana, Logstash, Filebeat | ES `1/1 Running` × 3, Kibana `1/1 Running` |
| 3 | Strimzi Operator | `1/1 Running` |
| 4 | Kafka Broker × 3 | `1/1 Running` × 3 |
| 5 | Prometheus × 2, Grafana × 2, Thanos, AlertManager | 전체 `Running` |

---

## monitoring-stack 단독 배포

Prometheus + Grafana 스택만 별도로 배포할 때 사용한다.

---

### 1. Helm 저장소 추가

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo add stevehipwell https://stevehipwell.github.io/helm-charts/
helm repo update
```

### 2. 의존성 다운로드

```bash
helm dependency update ./monitoring-stack
```

### 3. 설치

> ⚠️ 릴리즈 이름은 반드시 `monitoring-stack` 으로 고정한다.

```bash
helm install monitoring-stack ./monitoring-stack \
  -n monitoring \
  --create-namespace
```

---

### 상태 확인

```bash
# 전체 Pod 상태
kubectl get pods -n monitoring

# Grafana Pod 2개 확인
kubectl get pods -n monitoring -l app.kubernetes.io/name=grafana

# NodePort 30300 확인
kubectl get svc -n monitoring monitoring-stack-grafana
```

---

### 업그레이드

```bash
helm upgrade monitoring-stack ./monitoring-stack -n monitoring
```

---

### 제거

```bash
helm uninstall monitoring-stack -n monitoring
```

> ⚠️ PVC는 자동으로 삭제되지 않는다. 필요 시 아래 명령으로 수동 삭제한다.

```bash
kubectl delete pvc -n monitoring -l app.kubernetes.io/instance=monitoring-stack
```
