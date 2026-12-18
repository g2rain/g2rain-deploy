-- =============================================
-- g2rain_model_nexus 数据库表结构
-- MySQL 8.0 版本
-- =============================================

-- 创建数据库
CREATE DATABASE IF NOT EXISTS `g2rain_model_nexus` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE `g2rain_model_nexus`;

-- =============================================
-- 1. 模型服务目录 (model_service_catalog)
-- =============================================
DROP TABLE IF EXISTS `model_service_catalog`;

CREATE TABLE `model_service_catalog` (
    `id` BIGINT NOT NULL COMMENT                                                                        '主键标识',
    `model_name` VARCHAR(128) NOT NULL COMMENT                                                          '模型调用标识',
    `model_type` VARCHAR(32) NOT NULL COMMENT                                                           '模型类型[LLM,VECTOR,RERANK]',
    `resource_type` VARCHAR(32) NOT NULL COMMENT                                                        '资源类型[MARKET:模型广场资源,CUSTOM:自定义资源]',
    `provider` VARCHAR(64) NOT NULL COMMENT                                                             '模型供应商',
    `protocol` VARCHAR(64) NOT NULL COMMENT                                                             '模型协议类型',
    `base_url` VARCHAR(255) NOT NULL COMMENT                                                            '模型服务地址',
    `api_key` VARCHAR(512) DEFAULT NULL COMMENT                                                         '访问密钥',
    `status` VARCHAR(32) NOT NULL DEFAULT 'ACTIVE' COMMENT                                              '状态[ACTIVE:启用,INACTIVE:禁用]',
    `vision` TINYINT DEFAULT NULL COMMENT                                                               '支持图片输入[0:否,1:是]，LLM 必填',
    `video` TINYINT DEFAULT NULL COMMENT                                                                '支持视频输入[0:否,1:是]，LLM 必填',
    `tool_calling` TINYINT DEFAULT NULL COMMENT                                                         '支持函数调用[0:否,1:是]，LLM 必填',
    `reasoning` TINYINT DEFAULT NULL COMMENT                                                            '推理模型[0:否,1:是]，LLM 必填',
    `context_window` INT DEFAULT NULL COMMENT                                                           '上下文窗口 token 数',
    `max_tokens` INT DEFAULT NULL COMMENT                                                               '最大输出 token 数',
    `extra_body` JSON DEFAULT NULL COMMENT                                                              '附加请求参数（JSON 对象）',
    `description` VARCHAR(500) DEFAULT NULL COMMENT                                                     '说明',
    `create_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP COMMENT                                      '创建时间',
    `update_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT          '更新时间',
    `version` INT NOT NULL DEFAULT 0 COMMENT                                                            '版本号',
    `delete_flag` TINYINT NOT NULL DEFAULT 0 COMMENT                                                    '删除标识[0:未删除,1:已删除]',
    PRIMARY KEY (`id`),
    INDEX idx_resource_type (`resource_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT=                             '模型服务目录';

-- =============================================
-- 2. 模型服务配置 (model_service_profile)
-- =============================================
DROP TABLE IF EXISTS `model_service_profile`;

CREATE TABLE `model_service_profile` (
    `id` BIGINT NOT NULL COMMENT                                                                        '主键标识',
    `organ_id` BIGINT NOT NULL COMMENT                                                                  '机构标识',
    `catalog_id` BIGINT NOT NULL COMMENT                                                                '模型服务目录标识',
    `model_type` VARCHAR(32) NOT NULL COMMENT                                                           '模型类型[LLM,VECTOR,RERANK]，取自目录',
    `display_name` VARCHAR(64) NOT NULL COMMENT                                                         '展示名称',
    `selectable` TINYINT NOT NULL DEFAULT 1 COMMENT                                                     '对话可选[0:否, 1:是]',
    `default_flag` TINYINT NOT NULL DEFAULT 0 COMMENT                                                   '默认标识[0:否, 1:是]，同机构同类型唯一',
    `max_tokens` INT DEFAULT NULL COMMENT                                                               '最大输出 token 数',
    `context_window` INT DEFAULT NULL COMMENT                                                           '上下文窗口 token 数',
    `extra_body` JSON DEFAULT NULL COMMENT                                                              '附加请求参数（JSON 对象）',
    `status` VARCHAR(32) NOT NULL DEFAULT 'ACTIVE' COMMENT                                              '状态[ACTIVE:启用, INACTIVE:禁用]',
    `description` VARCHAR(500) DEFAULT NULL COMMENT                                                     '模型说明',
    `create_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP COMMENT                                      '创建时间',
    `update_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT          '更新时间',
    `version` INT NOT NULL DEFAULT 0 COMMENT                                                            '记录版本',
    `delete_flag` TINYINT NOT NULL DEFAULT 0 COMMENT                                                    '删除标识[0:未删除, 1:已删除]',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_organ_type_default` (`organ_id`, `model_type`, (IF(delete_flag = 0 AND default_flag = 1, 0, NULL)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT=                             '模型服务配置';

-- =============================================
-- 3. 模型用量记录 (model_usage_record)
-- =============================================
DROP TABLE IF EXISTS `model_usage_record`;

CREATE TABLE `model_usage_record` (
    `id` BIGINT NOT NULL COMMENT                                                                        '主键标识',
    `organ_id` BIGINT NOT NULL COMMENT                                                                  '机构标识',
    `profile_id` BIGINT NOT NULL COMMENT                                                                '模型服务配置标识',
    `catalog_id` BIGINT NOT NULL COMMENT                                                                '模型服务目录标识',
    `protocol` VARCHAR(64) NOT NULL COMMENT                                                             '模型协议类型',
    `provider` VARCHAR(64) NOT NULL COMMENT                                                             '模型供应商',
    `model_name` VARCHAR(128) NOT NULL COMMENT                                                          '调用模型标识',
    `prompt_tokens` INT NOT NULL DEFAULT 0 COMMENT                                                      '输入 token 数',
    `completion_tokens` INT NOT NULL DEFAULT 0 COMMENT                                                  '输出 token 数',
    `total_tokens` INT NOT NULL DEFAULT 0 COMMENT                                                       '总 token 数',
    `image_count` INT NOT NULL DEFAULT 0 COMMENT                                                        '生成图片张数',
    `create_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP COMMENT                                      '创建时间',
    `update_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT          '更新时间',
    `version` INT NOT NULL DEFAULT 0 COMMENT                                                            '记录版本',
    PRIMARY KEY (`id`),
    INDEX `idx_profile_id` (`profile_id`),
    INDEX `idx_organ_create_time` (`organ_id`, `create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT=                             '模型用量记录';

-- =============================================
-- 4. 视频生成任务 (video_task)
-- =============================================
DROP TABLE IF EXISTS `video_task`;

CREATE TABLE `video_task` (
    `id` BIGINT NOT NULL COMMENT                                                                        '主键标识',
    `organ_id` BIGINT NOT NULL COMMENT                                                                  '机构标识',
    `profile_id` BIGINT NOT NULL COMMENT                                                                '模型服务配置标识',
    `provider_task_id` VARCHAR(128) NOT NULL COMMENT                                                    '厂商任务标识',
    `status` VARCHAR(32) NOT NULL COMMENT                                                               '状态[queued:排队中, in_progress:生成中, completed:已完成, failed:失败]',
    `create_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP COMMENT                                      '创建时间',
    `update_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT          '更新时间',
    `version` INT NOT NULL DEFAULT 0 COMMENT                                                            '记录版本',
    `delete_flag` TINYINT NOT NULL DEFAULT 0 COMMENT                                                    '删除标识[0:未删除, 1:已删除]',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_organ_provider_task` (`organ_id`, `provider_task_id`, (IF(delete_flag = 0, 0, NULL)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT=                             '视频生成任务';

-- 本地/开发示例：先写 catalog，再写租户 organ_id=3 的 profile
INSERT INTO `model_service_catalog` (`id`, `model_name`, `model_type`, `resource_type`, `provider`, `protocol`, `base_url`, `api_key`, `status`, `vision`, `video`, `tool_calling`, `reasoning`, `context_window`, `max_tokens`, `extra_body`, `description`)
VALUES (1, 'DeepSeek-V4-Flash-BW', 'LLM',    'MARKET', 'DeepSeek大语言模型', 'OPENAI', 'https://g2rain.com/api/model/v1', 'sk-xxx', 'ACTIVE', 0, 0, 1, 0, 128000, 8192, NULL, '千问大模型DeepSeek-V4-Flash'),
       (2, 'Qwen3-8B-BW',          'LLM',    'MARKET', '千问大模型Qwen3-8B', 'OPENAI', 'https://g2rain.com/api/model/v1', 'sk-xxx', 'ACTIVE', 0, 0, 1, 0, 32768, 8192, '{"chat_template_kwargs": {"enable_thinking": false}}', '千问大模型Qwen3-8B'),
       (3, 'Qwen3-Embedding-8B',   'VECTOR', 'CUSTOM', '千问向量模型',       'OPENAI', 'https://g2rain.com/api/model/v1', 'sk-xxx', 'ACTIVE', NULL, NULL, NULL, NULL, NULL, NULL, NULL, '千问自建向量模型'),
       (5, 'bge-reranker-v2-m3',   'RERANK', 'CUSTOM', '千问重排序模型',      'OPENAI', 'https://g2rain.com/api/model/v1', 'sk-xxx', 'ACTIVE', NULL, NULL, NULL, NULL, NULL, NULL, NULL, '千问重排序模型');

INSERT INTO `model_service_profile` (`id`, `organ_id`, `catalog_id`, `model_type`, `display_name`, `selectable`, `default_flag`, `max_tokens`, `status`, `description`)
VALUES (6, 3, 1, 'LLM',    'DeepSeek-V4-Flash',  1, 1, 8192, 'ACTIVE', '千问大模型DeepSeek-V4-Flash'),
       (7, 3, 2, 'LLM',    'Qwen3-8B',           0, 0, 4096, 'ACTIVE', '千问大模型Qwen3-8B'),
       (8, 3, 3, 'VECTOR', 'Qwen3-Embedding-8B', 0, 1, NULL,  'ACTIVE', '千问自建向量模型'),
       (9, 3, 5, 'RERANK', 'bge-reranker-v2-m3', 0, 1, NULL,  'ACTIVE', '千问重排序模型');
