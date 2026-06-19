# itandi-bigquery

[BigQuery (itandi-data)](https://console.cloud.google.com/bigquery?project=itandi-data) に接続してクエリを実行するためのリポジトリです。

## 前提

- Google Cloud SDK (`gcloud`, `bq`) がインストール済み
- `itandi-data` プロジェクトへのアクセス権限がある Google アカウント

## セットアップ

### 1. 認証

#### Python SDK（推奨）

Application Default Credentials (ADC) を使います。未設定の場合:

```bash
gcloud auth application-default login
```

ブラウザで Google アカウントにログインしてください。

#### bq CLI を使う場合

`bq` コマンドは `gcloud auth login` が別途必要です:

```bash
gcloud auth login
gcloud config set project itandi-data
```

### 2. Python 環境

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

### 3. 接続確認

```bash
python scripts/query.py "SELECT 1 AS test"
```

## クエリの実行方法

### Python スクリプト

```bash
# インライン SQL
python scripts/query.py "SELECT COUNT(*) FROM \`dataset.table\`"

# SQL ファイル
python scripts/query.py -f queries/example.sql

# 行数制限
python scripts/query.py -n 100 "SELECT * FROM \`dataset.table\` LIMIT 1000"
```

### bq CLI

```bash
bq query --project_id=itandi-data --use_legacy_sql=false \
  'SELECT 1 AS test'
```

### Python コード

```python
from google.cloud import bigquery

client = bigquery.Client(project="itandi-data")
rows = client.query("SELECT 1 AS test").result()
for row in rows:
    print(dict(row))
```

## プロジェクト設定

| 項目 | 値 |
|------|-----|
| GCP プロジェクト | `itandi-data` |
| BigQuery コンソール | https://console.cloud.google.com/bigquery?project=itandi-data |

## ワンコマンドセットアップ

```bash
./scripts/setup.sh
```

## 必要な IAM 権限

`itandi-data` プロジェクトでクエリを実行するには、少なくとも以下が必要です:

- `roles/bigquery.user`（または `bigquery.jobs.create` 権限）
- `roles/serviceusage.serviceUsageConsumer`（`serviceusage.services.use` 権限）

権限がない場合は [IAM 管理画面](https://console.developers.google.com/iam-admin/iam?project=itandi-data) で管理者に付与を依頼してください。

## トラブルシューティング

| 症状 | 対処 |
|------|------|
| `ModuleNotFoundError: google` | `pip install -r requirements.txt` |
| `You do not currently have an active account` (bq) | `gcloud auth login` |
| ADC エラー (Python) | `gcloud auth application-default login` |
| `serviceusage.services.use` 403 エラー | Service Usage Consumer ロールを付与してもらう |
| 権限エラー | `itandi-data` への BigQuery 権限を管理者に依頼 |
