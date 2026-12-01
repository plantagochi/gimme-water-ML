#!/bin/bash

# aws s3 cp \
#     s3://image-dataset-370361598716-ap-northeast-2-an/collector_002/ \
#     ./photos/collector_002 \
#     --recursive \
#     --profile plantagochi-iot

aws s3 sync \
    s3://plantagochi-s3-623234913498-ap-northeast-2-an/PLNT-A0B1C2D3/16/ \
    ./photos/recent \
    --profile plantagochi-recent