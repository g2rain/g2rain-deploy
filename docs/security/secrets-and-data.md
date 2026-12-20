# 安全、密钥与数据

## 环境凭据

`env.example` 中的固定密码和认证材料仅能作为本地示例。生产环境必须使用独立强凭据和受控 Secret 注入，限制文件权限，避免通过命令行、日志、备份或工单泄露。

## 应用密钥

仓库当前跟踪多个 `config/g2rain-*-app/keys/` 目录，其中包含命名为私钥的 PEM/DER 文件。它们必须视为不可信的演示材料：禁止生产复用，并应决定是否从当前版本及 Git 历史移除。若曾在任何环境使用，必须立即轮换对应密钥。

生成脚本输出的新私钥只应写入部署主机的受限 Secret 路径，不应再次提交。公钥与 IAM key id 的分发也需要版本和信任链管理。

## 数据与网络

- MySQL、Redis、Nacos 和 Kafka 不应直接暴露到不可信网络。
- Docling Serve / Milvus 由 `business.d/g2rain-knowledge.yml` 编排，默认分别映射宿主机 `DOCLING_PORT`（5001）与 `MILVUS_PORT`（19530）供运维联调；生产环境必须限制访问来源（安全组/防火墙），不得对不可信网络开放。
- Milvus 必须保持鉴权开启。容器启动时用 `MILVUS_BOOTSTRAP_TOKEN` 幂等创建知识库 collection，再用 `MILVUS_TOKEN`（`username:password`）幂等创建业务角色/用户并授权该 collection（`config/milvus/init-knowledge-user.sh`）。用户已存在时不改密。生产环境须用强密码经受控 Secret 注入，并建议修改默认 root 密码且同步 `MILVUS_BOOTSTRAP_TOKEN`；改密后必须 recreate milvus，否则健康检查不会通过。不得把真实凭据提交到仓库。
- Milvus 的持久化目录为 `data/milvus/`，其中包含向量数据、嵌入式 etcd 和本地 WAL，必须整体纳入备份与恢复演练。`milvus` 容器启动时会将该目录 `chown` 为容器内 `milvus` 用户后再降权运行；勿依赖仅 root 可写的长期权限。知识原文件和解析产物默认持久化在 `data/g2rain-knowledge/`（由 `business.d/g2rain-knowledge.yml` 挂载），须独立备份。
- Elasticsearch 默认不发布宿主机端口，仍必须保留认证。`ELASTICSEARCH_PASSWORD` 只供初始化容器使用；业务服务使用权限仅限读写别名的 `ELASTICSEARCH_KNOWLEDGE_USERNAME` / `ELASTICSEARCH_KNOWLEDGE_PASSWORD`。初始化不会为既有账号改密，变更密码应由受控变更流程显式完成。`data/elasticsearch/`（索引）与 `data/elasticsearch-snapshots/`（快照）均可能含敏感知识文本、元数据和向量，必须加密备份并限制访问。
- 生产端口、网络策略、TLS、备份和最小权限由部署环境负责。
- Nginx/Gateway 转发的身份头必须只在可信网络内建立与传播。
- 日志和备份可能含 Token、用户数据及连接信息，应限制访问和保留周期。

## 执行边界

`service_config.d/*.conf` 会被 `source`，`build_cmd` 会直接执行，源码仓库的 `build.sh` 也进入信任边界。只允许受评审的映射、仓库和提交参与部署。
