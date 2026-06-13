#!/bin/bash
cd "$(dirname "$0")"
export PYTHONPATH="$(pwd)/../face-core:$(pwd)"
uvicorn lixiang_api.main:app --host 0.0.0.0 --port 8788 --reload
