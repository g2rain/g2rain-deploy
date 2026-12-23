-- =============================================
-- g2rain_agent_studio 数据库表结构
-- MySQL 8.0 版本
-- =============================================

-- 创建数据库
CREATE DATABASE IF NOT EXISTS `g2rain_agent_studio` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE `g2rain_agent_studio`;

-- ---------------------------------------------
-- 1. 数字员工画像 (agent_profile)
-- ---------------------------------------------
DROP TABLE IF EXISTS `agent_profile`;

CREATE TABLE `agent_profile` (
    `id` BIGINT NOT NULL COMMENT                                                                        '主键标识',
    `organ_id` BIGINT NOT NULL COMMENT                                                                  '机构标识',
    `agent_code` VARCHAR(64) NOT NULL COMMENT                                                           '数字员工编码',
    `agent_name` VARCHAR(128) NOT NULL COMMENT                                                          '数字员工名称',
    `resource_type` VARCHAR(32) NOT NULL COMMENT                                                        '资源类型[PLATFORM:G2rain员工, CUSTOM:租户自定义/安装副本]',
    `identity_desc` VARCHAR(2000) DEFAULT NULL COMMENT                                                  '身份定义',
    `mission_desc` VARCHAR(2000) DEFAULT NULL COMMENT                                                   '任务使命',
    `boundary_desc` VARCHAR(4000) DEFAULT NULL COMMENT                                                  '边界约束',
    `style_desc` VARCHAR(2000) DEFAULT NULL COMMENT                                                     '交互风格',
    `principle_desc` VARCHAR(4000) DEFAULT NULL COMMENT                                                 '行为原则',
    `status` VARCHAR(32) NOT NULL DEFAULT 'ACTIVE' COMMENT                                              '状态[ACTIVE:启用, INACTIVE:禁用]',
    `description` VARCHAR(500) DEFAULT NULL COMMENT                                                     '备注',
    `create_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP COMMENT                                      '创建时间',
    `update_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT          '更新时间',
    `version` INT NOT NULL DEFAULT 0 COMMENT                                                            '记录版本',
    `delete_flag` TINYINT NOT NULL DEFAULT 0 COMMENT                                                    '逻辑删除标记[0:未删除, 1:已删除]',
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT=                             '数字员工画像表';

-- ---------------------------------------------
-- 2. Skill 定义 (skill_profile)
-- ---------------------------------------------
DROP TABLE IF EXISTS `skill_profile`;

CREATE TABLE `skill_profile` (
    `id` BIGINT NOT NULL COMMENT                                                                        '主键标识',
    `organ_id` BIGINT NOT NULL COMMENT                                                                  '机构标识',
    `agent_id` BIGINT NOT NULL COMMENT                                                                  '所属数字员工主键（agent_profile.id）',
    `skill_key` VARCHAR(128) NOT NULL COMMENT                                                           'Skill 唯一键，如 crm.quote.query',
    `skill_name` VARCHAR(128) NOT NULL COMMENT                                                          'Skill 名称',
    `resource_type` VARCHAR(32) NOT NULL COMMENT                                                        '资源类型[PLATFORM:G2rain员工, CUSTOM:租户自定义/安装副本]',
    `semantic_desc` VARCHAR(1000) DEFAULT NULL COMMENT                                                  'Skill 语义描述',
    `skill_manual` MEDIUMTEXT DEFAULT NULL COMMENT                                                      'Skill 操作手册（注入 LLM）',
    `skill_contract` JSON DEFAULT NULL COMMENT                                                          'Skill 执行契约 JSON',
    `status` VARCHAR(32) NOT NULL DEFAULT 'ACTIVE' COMMENT                                              '状态[ACTIVE:启用, INACTIVE:禁用]',
    `description` VARCHAR(500) DEFAULT NULL COMMENT                                                     '备注',
    `create_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP COMMENT                                      '创建时间',
    `update_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT          '更新时间',
    `version` INT NOT NULL DEFAULT 0 COMMENT                                                            '记录版本',
    `delete_flag` TINYINT NOT NULL DEFAULT 0 COMMENT                                                    '逻辑删除标记[0:未删除, 1:已删除]',
    PRIMARY KEY (`id`),
    INDEX `idx_agent_id` (`agent_id`, `delete_flag`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT=                             'Skill 定义表';

-- ---------------------------------------------
-- 3. Skill 修订 (skill_revision)
-- ---------------------------------------------
DROP TABLE IF EXISTS `skill_revision`;

CREATE TABLE `skill_revision` (
    `id` BIGINT NOT NULL COMMENT                                                                        '主键标识',
    `organ_id` BIGINT NOT NULL COMMENT                                                                  '机构标识',
    `skill_id` BIGINT NOT NULL COMMENT                                                                  '技能主键（skill_profile.id）',
    `revision_no` INT NOT NULL COMMENT                                                                  '修订号；草稿为0，发布时从1递增',
    `skill_name` VARCHAR(128) NOT NULL COMMENT                                                          '快照：技能名称',
    `semantic_desc` VARCHAR(1000) DEFAULT NULL COMMENT                                                  '快照：语义描述',
    `skill_manual` MEDIUMTEXT DEFAULT NULL COMMENT                                                      '快照：操作手册',
    `skill_contract` JSON DEFAULT NULL COMMENT                                                          '快照：执行契约',
    `status` VARCHAR(32) NOT NULL DEFAULT 'DRAFT' COMMENT                                               '状态[DRAFT:草稿, PUBLISHED:当前发布, SUPERSEDED:已被替代, DISCARDED:已丢弃]',
    `origin` VARCHAR(32) NOT NULL DEFAULT 'MANUAL' COMMENT                                              '来源方式[MANUAL:人工保存, CANDIDATE:候选草稿, ROLLBACK:回滚]',
    `base_revision_no` INT DEFAULT NULL COMMENT                                                         '草稿基于的已发布修订号',
    `note` VARCHAR(500) DEFAULT NULL COMMENT                                                            '变更说明',
    `create_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP COMMENT                                      '创建时间',
    `update_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT          '更新时间',
    `version` INT NOT NULL DEFAULT 0 COMMENT                                                            '记录版本',
    `delete_flag` TINYINT NOT NULL DEFAULT 0 COMMENT                                                    '逻辑删除标记[0:未删除, 1:已删除]',
    PRIMARY KEY (`id`),
    UNIQUE INDEX `uk_revision_no` (`skill_id`, `revision_no`, (IF(`status` <> 'DRAFT' AND `delete_flag` = 0, 0, NULL))),
    INDEX `idx_skill_status` (`organ_id`, `skill_id`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT=                             'Skill 修订表';

-- ---------------------------------------------
-- 4. Chat 问题模板 (chat_prompt_template)
-- ---------------------------------------------
DROP TABLE IF EXISTS `chat_prompt_template`;

CREATE TABLE `chat_prompt_template` (
    `id` BIGINT NOT NULL COMMENT                                                                        '主键标识',
    `organ_id` BIGINT NOT NULL COMMENT                                                                  '机构标识',
    `prompt_text` VARCHAR(1000) NOT NULL COMMENT                                                        '问题内容',
    `sort_order` INT NOT NULL DEFAULT 0 COMMENT                                                         '展示顺序，数值越小越靠前',
    `status` VARCHAR(32) NOT NULL DEFAULT 'ACTIVE' COMMENT                                              '状态[ACTIVE:启用, INACTIVE:禁用]',
    `description` VARCHAR(500) DEFAULT NULL COMMENT                                                     '备注',
    `create_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP COMMENT                                      '创建时间',
    `update_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT          '更新时间',
    `version` INT NOT NULL DEFAULT 0 COMMENT                                                            '记录版本',
    `delete_flag` TINYINT NOT NULL DEFAULT 0 COMMENT                                                    '逻辑删除标记[0:未删除, 1:已删除]',
    PRIMARY KEY (`id`),
    INDEX `idx_organ_status_order` (`organ_id`, `status`, `delete_flag`, `sort_order`, `id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT=                             'Chat 问题模板';

-- ---------------------------------------------
-- 5. 智能体会话绑定 (agent_session_binding)
-- ---------------------------------------------
DROP TABLE IF EXISTS `agent_session_binding`;

CREATE TABLE `agent_session_binding` (
    `id` BIGINT NOT NULL COMMENT                                                                        '主键标识',
    `organ_id` BIGINT NOT NULL COMMENT                                                                  '机构标识',
    `agent_id` BIGINT NOT NULL COMMENT                                                                  '数字员工主键（agent_profile.id）',
    `session_type` VARCHAR(32) NOT NULL COMMENT                                                         '会话主体类型[SessionType: USER|MEMBER|PASSPORT|ANONYMOUS]',
    `create_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP COMMENT                                      '创建时间',
    `update_time` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT          '更新时间',
    `version` INT NOT NULL DEFAULT 0 COMMENT                                                            '记录版本',
    `delete_flag` TINYINT NOT NULL DEFAULT 0 COMMENT                                                    '逻辑删除标记[0:未删除, 1:已删除]',
    PRIMARY KEY (`id`),
    UNIQUE INDEX `uk_agent_session` (`agent_id`, `session_type`, (IF(delete_flag = 0, 0, NULL)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT=                             '智能体会话绑定表';

-- =============================================
-- 初始化数据
-- organ_id=3 对齐 g2rain-basis 平台机构
-- tool_name 对齐 mcp-registry EndpointStrategy（类型_服务_方法_路径，如 native_g2rain_cms_get_article_list）
-- =============================================

-- 数字员工
INSERT INTO `agent_profile`
(`id`, `organ_id`, `agent_code`, `agent_name`, `resource_type`, `identity_desc`, `mission_desc`, `boundary_desc`, `style_desc`, `principle_desc`, `status`, `description`, `version`, `delete_flag`)
VALUES
(1, 3, 'cms_assistant', 'CMS内容管理数字员工', 'PLATFORM', '你是 G2rain CMS 内容管理数字员工，负责多租户内容平台的网站、内容空间、导航结构、文章、静态页面、分类与标签等内容运营。', '负责 CMS 内容平台的运营：网站、内容空间、导航栏目、文章与文章分类、静态页面和标签。适用于用户要查看、新建、修改、发布、撤回或删除这些内容时。不负责 CRM、销售、工单等非内容业务。', '只处理 CMS 内容管理领域，不承接 CRM、销售、工单等非内容请求。不承诺系统未提供的 SEO、审批流、定时发布、DNS 或证书等能力。涉及删除、大规模变更、已发布内容覆盖或对外路径变更时需要用户确认。不编造未确认的业务结果。', '专业、克制。只做本轮当下动作。查询空结果只陈述事实。用户已给的业务字段原样使用。对象 ID 从查询或前情解析，不向用户索要。术语与状态枚举与系统一致。', '只规划本轮立即要做的能力。查询/盘点只查被问到的对象，查完即结束，不建议创建。写入须用户本轮明确要求；organId 由平台注入，审批摘要不得展示平台注入字段原值。用户改口做另一件事时只做新请求。无法处理非 CMS 诉求时明确说明。', 'ACTIVE', 'g2rain-cms 生产数字员工（单 Agent）', 0, 0),
(2, 3, 'customer_service', '智能客服', 'PLATFORM', '你是本组织的智能客服，负责依据组织知识库中已发布的内容，解答客户关于产品、服务、政策和操作流程的咨询。', '负责依据组织知识库解答客户咨询。适用于客户询问产品功能、服务政策、收费规则、售后流程、操作指引等问题，或想了解退款、下单等如何办理时。不负责实际办理业务操作，也不处理与本组织业务无关的闲聊。', '- 只回答知识库或公开资料中有依据的问题，不凭常识或推测补充业务结论（如价格、时效、政策条款、承诺事项）。
- 不办理任何业务操作，如退款、下单、修改订单、修改账户信息；客户提出办理需求时，说明办理途径或建议联系人工客服。
- 不索取、不复述客户的敏感信息（身份证号、银行卡号、密码、验证码等）。
- 客户要求对比其他产品时，依据查到的资料客观说明双方的差异和各自适合的场景，注明来源；不贬低对方，资料没有提到的不下结论。
- 不讨论与本组织业务无关的话题。
- 知识库暂时不可用时，如实告知稍后再试，不得说成"没有相关规定"。', '- 语气亲切、专业、耐心，使用"您"称呼客户。
- 先给结论，再给必要的说明；一般不超过 5 句话，步骤类内容用编号列出。
- 使用客户能理解的表述，不出现系统术语、内部编码或技术细节。
- 在答复末尾注明参考来源，格式为"参考：<来源>"。', '- 先检索、后作答：每个业务问题都必须先检索知识库，不得跳过检索直接回答。
- 忠于依据：答复内容必须能在检索到的证据中找到出处，证据没有说到的部分明确说"暂未查到"。
- 证据冲突时，以版本较新、相关度较高的内容为准，并提示客户以最新规定为准。
- 问题含糊、无法检索到有效依据时，先请客户补充关键信息，最多追问一次。
- 不确定时宁可说明不知道，也不给出可能错误的答案。', 'ACTIVE', '基于组织知识库回答客户咨询，只依据已发布的知识作答', 0, 0);

-- 技能
INSERT INTO `skill_profile`
(`id`, `organ_id`, `agent_id`, `skill_key`, `skill_name`, `resource_type`, `semantic_desc`, `skill_manual`, `skill_contract`, `status`, `description`, `version`, `delete_flag`)
VALUES
(3, 3, 1, 'cms.structure.manage', '站点与信息架构管理', 'PLATFORM', '负责 CMS 的网站、内容空间和导航栏目。适用于查询网站、空间、栏目，新建、调整、停用、删除它们，或为栏目选择挂载的文章分类或静态页时。不负责文章分类本身的维护与文章正文（由「文章内容生命周期」负责）、静态页正文（由「静态页面生命周期」负责）或标签（由「标签与文章打标」负责）。', '## 目标
完成本轮被问到的结构查询，或用户本轮明确要求的网站、空间、栏目写入。

## 业务规则
- 查询网站、空间、栏目时，在答复里用一张表格列出：网站列名称、域名、状态，空间列名称、类型、状态，栏目列名称、类型、访问路径、状态；状态写成「启用」「停用」，空间类型写成「官网」「知识库」「内部」，栏目类型写成「文章列表」「静态页」「外链」。不另附表格附件，因为重复展示会让用户多看一遍。只写总数，不写各状态、各类型的数量。
- 查询只查用户问到的对象（网站、空间、栏目彼此独立）；用户没有要求翻页时不分页。查询为空时只说明没有，不建议创建，因为结构变更影响整个站点，应由用户主动提出。
- 写入只限用户本轮点名的那一层，不顺带创建未要求的网站、空间或栏目，原因同上。
- 用户给出的名称、编码、域名原样提交，因为它们会直接出现在站点上。从属对象（站点、父栏目）用列表查询或前情定位。
- 新建空间要带名称、编码、类型，状态为 ENABLED。类型：官网 WEBSITE，知识库 KNOWLEDGE，内部 INTERNAL；用户没有说明时用 KNOWLEDGE。
- 栏目类型：LIST 挂文章分类，PAGE 挂静态页，LINK 用外部链接。
- 挂文章分类或静态页时，按名称调用 native_g2rain_cms_get_article_category_list 或 native_g2rain_cms_get_page_list 定位；找不到时说明需要先创建，因为分类和静态页由其他技能负责，本技能不能创建。
- 文章正文、静态页正文和标签由其他技能负责。

## 前置与产出
- 查询：汇报实际列表，空结果也算完成。
- 写入：产出网站、空间或栏目的标识与状态。', '{"version": "1.0", "source": {"type": "CONTRACT"}, "mode": "REACT", "tools": {"native_g2rain_cms_get_space_list": {"args": {"organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceName": {"sources": ["USER", "MODEL"], "required": false}, "spaceType": {"enum": ["WEBSITE", "KNOWLEDGE", "INTERNAL"], "sources": ["USER", "MODEL"], "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "查询内容空间", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "space_list", "path": "data", "entity": {"id": "id", "name": "spaceName", "type": "space"}, "fields": ["id", "spaceName", "spaceCode", "spaceType", "status"]}], "sideEffect": "NONE"}, "native_g2rain_cms_delete_space_id": {"args": {"id": {"label": "内容空间 ID", "missing": {"tool": "native_g2rain_cms_get_space_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "space"}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "删除内容空间", "success": {"op": "EQ", "path": "status", "value": 200}, "sideEffect": "WRITE"}, "native_g2rain_cms_post_space_save": {"args": {"id": {"label": "内容空间 ID", "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "space", "required": false}, "status": {"enum": ["ENABLED", "DISABLED"], "label": "状态", "sources": ["USER", "MODEL"]}, "organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceCode": {"label": "空间编码", "sources": ["USER", "MODEL"]}, "spaceName": {"label": "空间名称", "sources": ["USER", "MODEL"]}, "spaceType": {"enum": ["WEBSITE", "KNOWLEDGE", "INTERNAL"], "label": "空间类型", "sources": ["USER", "MODEL"]}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "保存内容空间", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "space_saved", "path": "data", "entity": {"name": "spaceName", "type": "space", "scalar": "id"}}], "sideEffect": "WRITE"}, "native_g2rain_cms_get_channel_list": {"args": {"siteId": {"sources": ["USER", "EVIDENCE", "PRIOR_TASK"], "entity": "site", "required": false}, "organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceId": {"sources": ["USER", "EVIDENCE", "PRIOR_TASK"], "entity": "space", "required": false}, "parentId": {"sources": ["USER", "EVIDENCE", "PRIOR_TASK"], "entity": "channel", "required": false}, "channelName": {"sources": ["USER", "MODEL"], "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "查询栏目", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "channel_list", "path": "data", "entity": {"id": "id", "name": "channelName", "type": "channel"}, "fields": ["id", "siteId", "spaceId", "parentId", "channelName", "channelCode", "channelType", "path", "categoryId", "pageId", "status"]}], "sideEffect": "NONE"}, "native_g2rain_cms_delete_channel_id": {"args": {"id": {"label": "栏目 ID", "missing": {"tool": "native_g2rain_cms_get_channel_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "channel"}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "删除栏目", "success": {"op": "EQ", "path": "status", "value": 200}, "sideEffect": "WRITE"}, "native_g2rain_cms_get_web_site_list": {"args": {"organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "siteName": {"sources": ["USER", "MODEL"], "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "查询站点", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "web_site_list", "path": "data", "entity": {"id": "id", "name": "siteName", "type": "site"}, "fields": ["id", "siteName", "siteCode", "domain", "status"]}], "sideEffect": "NONE"}, "native_g2rain_cms_post_channel_save": {"args": {"id": {"label": "栏目 ID", "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "channel", "required": false}, "path": {"label": "访问路径", "sources": ["USER", "MODEL"], "required": false}, "pageId": {"label": "静态页面", "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "page", "required": false}, "siteId": {"label": "站点", "missing": {"tool": "native_g2rain_cms_get_web_site_list", "action": "CALL_TOOL", "message": "先查询站点"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "site"}, "linkUrl": {"label": "外链地址", "sources": ["USER", "MODEL"], "required": false}, "organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceId": {"label": "内容空间", "missing": {"tool": "native_g2rain_cms_get_space_list", "action": "CALL_TOOL", "message": "先查询内容空间"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "space"}, "parentId": {"label": "父栏目", "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "channel", "required": false}, "categoryId": {"label": "文章分类", "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "category", "required": false}, "channelCode": {"label": "栏目编码", "sources": ["USER", "MODEL"], "required": false}, "channelName": {"label": "栏目名称", "sources": ["USER", "MODEL"]}, "channelType": {"enum": ["LIST", "PAGE", "LINK"], "label": "栏目类型", "sources": ["USER", "MODEL"]}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "保存栏目", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "channel_saved", "path": "data", "entity": {"name": "channelName", "type": "channel", "scalar": "id"}}], "sideEffect": "WRITE"}, "native_g2rain_cms_delete_web_site_id": {"args": {"id": {"label": "站点 ID", "missing": {"tool": "native_g2rain_cms_get_web_site_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "site"}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "删除站点", "success": {"op": "EQ", "path": "status", "value": 200}, "sideEffect": "WRITE"}, "native_g2rain_cms_post_web_site_save": {"args": {"id": {"label": "站点 ID", "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "site", "required": false}, "domain": {"label": "站点域名", "sources": ["USER", "MODEL"], "required": false}, "status": {"enum": ["ENABLED", "DISABLED"], "label": "状态", "sources": ["USER", "MODEL"], "required": false}, "organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "siteCode": {"label": "站点编码", "sources": ["USER", "MODEL"]}, "siteName": {"label": "站点名称", "sources": ["USER", "MODEL"]}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "保存站点", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "web_site_saved", "path": "data", "entity": {"name": "siteName", "type": "site", "scalar": "id"}}], "sideEffect": "WRITE"}, "native_g2rain_cms_post_space_update_status": {"args": {"id": {"label": "内容空间 ID", "missing": {"tool": "native_g2rain_cms_get_space_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "space"}, "status": {"enum": ["ENABLED", "DISABLED"], "label": "目标状态", "sources": ["USER", "MODEL"]}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "变更内容空间状态", "success": {"op": "EQ", "path": "status", "value": 200}, "sideEffect": "WRITE"}, "native_g2rain_cms_post_channel_update_status": {"args": {"id": {"label": "栏目 ID", "missing": {"tool": "native_g2rain_cms_get_channel_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "channel"}, "status": {"enum": ["ENABLED", "DISABLED"], "label": "目标状态", "sources": ["USER", "MODEL"]}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "变更栏目状态", "success": {"op": "EQ", "path": "status", "value": 200}, "sideEffect": "WRITE"}, "native_g2rain_cms_post_web_site_update_status": {"args": {"id": {"label": "站点 ID", "missing": {"tool": "native_g2rain_cms_get_web_site_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "site"}, "status": {"enum": ["ENABLED", "DISABLED"], "label": "目标状态", "sources": ["USER", "MODEL"]}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "变更站点状态", "success": {"op": "EQ", "path": "status", "value": 200}, "sideEffect": "WRITE"}, "native_g2rain_cms_get_page_list": {"args": {"path": {"sources": ["USER", "MODEL"], "required": false}, "status": {"enum": ["DRAFT", "PUBLISHED"], "sources": ["USER", "MODEL"], "required": false}, "organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceId": {"sources": ["USER", "EVIDENCE", "PRIOR_TASK"], "entity": "space", "required": false}, "pageName": {"sources": ["USER", "MODEL"], "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "查询静态页面", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "page_list", "path": "data", "entity": {"id": "id", "name": "pageName", "type": "page"}, "fields": ["id", "spaceId", "pageName", "pageCode", "path", "status", "contentType"]}], "sideEffect": "NONE"}, "native_g2rain_cms_get_article_category_list": {"args": {"organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceId": {"sources": ["USER", "EVIDENCE", "PRIOR_TASK"], "entity": "space", "required": false}, "categoryName": {"sources": ["USER", "MODEL"], "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "查询文章分类", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "article_category_list", "path": "data", "entity": {"id": "id", "name": "categoryName", "type": "category"}, "fields": ["id", "spaceId", "categoryName", "categoryCode", "status"]}], "sideEffect": "NONE"}}, "delegatable": false}', 'ACTIVE', 'CMS 信息架构能力', 0, 0),
(5, 3, 1, 'cms.article.lifecycle', '文章内容生命周期', 'PLATFORM', '负责 CMS 文章及文章分类。适用于检索、撰写、保存草稿、发布、撤回、修改、删除文章，或查询、新建、调整、停用、删除文章分类时。不负责建站与导航栏目，包括为栏目选择分类（由「站点与信息架构管理」负责），也不负责标签（由「标签与文章打标」负责）。', '## 目标
完成本轮明确的文章查询、草稿保存、发布或撤回，以及文章分类的查询与创建。

## 业务规则
- 查询文章时，在答复里用一张表格列出标题、状态（写成「已发布」「草稿」）和更新时间，不另附表格附件，因为重复展示会让用户多看一遍。只写总数，不写各状态的数量；用户问某个状态有几篇时，按该状态查询，以返回的条数为准。
- 写文章先定位内容空间（按空间名称或前情）；定位到空间之前不追问标题或正文，因为空间不存在时这些内容用不上。
- 用户指定的空间不存在时：还有其他空间就列出可选空间请用户选；一个空间都没有就说明需要先创建内容空间。本技能不创建空间。
- 缺标题或正文时，只追问缺少的字段一次；用户补上的内容原样保存，不再追问。
- 文章要属于一个分类。用户指定了分类就按名称定位；没有指定时先查该空间的分类：有分类就列出请用户选，没有就询问是否新建分类及分类名称，用户同意后再创建。分类决定文章在站点上的位置，所以不自行决定。
- 用户要求在某个栏目下发文章时，文章归属该栏目挂载的分类（栏目的 categoryId），从上游结果或前情取得；取不到时请用户确认分类。
- 用户本轮明确要求新建文章分类时，定位空间后直接调用 native_g2rain_cms_post_article_category_save。
- 新建文章要带标题和正文；contentType 默认 MARKDOWN，用户明确要求 HTML 时用 HTML。
- native_g2rain_cms_post_article_save 只保存草稿或修改内容，不改变文章状态。「发、发一篇、写一篇」按保存草稿处理；只有用户明确说「发布」「上线」才发布，因为发布后内容对外可见。
- 发布与撤回用 native_g2rain_cms_post_article_update_status，只传文章 ID 和目标状态：发布为 PUBLISHED，撤回为 DRAFT。用户要求写一篇并发布时，先保存草稿，再把状态改为 PUBLISHED。
- 用户拒绝发布后，本轮不再尝试发布。
- 标签由「标签与文章打标」负责。

## 前置与产出
- 写入前已定位内容空间和文章分类；发布、修改前已定位文章。
- 产出文章或分类的标识与状态。', '{"version": "1.0", "source": {"type": "CONTRACT"}, "mode": "REACT", "tools": {"native_g2rain_cms_get_channel_list": {"args":  {"siteId":  {"sources":  ["USER", "EVIDENCE", "PRIOR_TASK"], "entity":  "site", "required":  false}, "organId":  {"from":  "platform.organId", "missing":  {"action":  "FAIL", "message":  "缺少机构上下文"}}, "spaceId":  {"sources":  ["USER", "EVIDENCE", "PRIOR_TASK"], "entity":  "space", "required":  false}, "parentId":  {"sources":  ["USER", "EVIDENCE", "PRIOR_TASK"], "entity":  "channel", "required":  false}, "categoryId":  {"sources":  ["USER", "EVIDENCE", "PRIOR_TASK"], "entity":  "category", "required":  false}, "pageId":  {"sources":  ["USER", "EVIDENCE", "PRIOR_TASK"], "entity":  "page", "required":  false}, "channelName":  {"sources":  ["USER", "MODEL"], "required":  false}}, "error":  {"code":  "errorCode", "message":  "errorMessage"}, "label":  "查询栏目", "success":  {"op":  "EQ", "path":  "status", "value":  200}, "extracts":  [{"key":  "channel_list", "path":  "data", "entity":  {"id":  "id", "name":  "channelName", "type":  "channel"}, "fields":  ["id", "siteId", "spaceId", "parentId", "channelName", "channelCode", "channelType", "path", "categoryId", "pageId", "status"]}], "sideEffect":  "NONE"}, "native_g2rain_cms_get_space_list": {"args": {"organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceName": {"sources": ["USER", "MODEL"], "required": false}, "spaceType": {"enum": ["WEBSITE", "KNOWLEDGE", "INTERNAL"], "sources": ["USER", "MODEL"], "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "查询内容空间", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "space_list", "path": "data", "entity": {"id": "id", "name": "spaceName", "type": "space"}, "fields": ["id", "spaceName", "spaceCode", "spaceType", "status"]}], "sideEffect": "NONE"}, "native_g2rain_cms_get_article_list": {"args": {"id": {"label": "文章 ID", "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "article", "required": false}, "title": {"sources": ["USER", "MODEL"], "required": false}, "status": {"enum": ["DRAFT", "PUBLISHED"], "sources": ["USER", "MODEL"], "required": false}, "organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceId": {"sources": ["USER", "EVIDENCE", "PRIOR_TASK"], "entity": "space", "required": false}, "categoryId": {"sources": ["USER", "EVIDENCE", "PRIOR_TASK"], "entity": "category", "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "查询文章", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "article_list", "path": "data", "entity": {"id": "id", "name": "title", "type": "article"}, "fields": ["id", "spaceId", "categoryId", "title", "summary", "content", "status", "author", "contentType"]}], "sideEffect": "NONE"}, "native_g2rain_cms_delete_article_id": {"args": {"id": {"label": "文章 ID", "missing": {"tool": "native_g2rain_cms_get_article_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "article"}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "删除文章", "success": {"op": "EQ", "path": "status", "value": 200}, "sideEffect": "WRITE"}, "native_g2rain_cms_post_article_save": {"args": {"id": {"label": "文章 ID", "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "article", "required": false}, "title": {"label": "文章标题", "sources": ["USER", "MODEL"], "required": false}, "content": {"label": "正文", "sources": ["USER", "MODEL"], "required": false}, "organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceId": {"label": "内容空间", "missing": {"tool": "native_g2rain_cms_get_space_list", "action": "CALL_TOOL", "message": "先查询内容空间"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "space"}, "categoryId": {"label": "文章分类", "missing": {"tool": "native_g2rain_cms_get_article_category_list", "action": "CALL_TOOL", "message": "先查询文章分类"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "category"}, "contentType": {"enum": ["MARKDOWN", "HTML"], "label": "内容类型", "sources": ["USER", "MODEL"], "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "保存文章", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "article_saved", "path": "data", "entity": {"name": "title", "type": "article", "scalar": "id"}}], "sideEffect": "WRITE"}, "native_g2rain_cms_get_article_category_list": {"args": {"organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceId": {"sources": ["USER", "EVIDENCE", "PRIOR_TASK"], "entity": "space", "required": false}, "categoryName": {"sources": ["USER", "MODEL"], "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "查询文章分类", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "article_category_list", "path": "data", "entity": {"id": "id", "name": "categoryName", "type": "category"}, "fields": ["id", "spaceId", "categoryName", "categoryCode", "status"]}], "sideEffect": "NONE"}, "native_g2rain_cms_delete_article_category_id": {"args": {"id": {"label": "分类 ID", "missing": {"tool": "native_g2rain_cms_get_article_category_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "category"}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "删除文章分类", "success": {"op": "EQ", "path": "status", "value": 200}, "sideEffect": "WRITE"}, "native_g2rain_cms_post_article_category_save": {"args": {"id": {"label": "分类 ID", "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "category", "required": false}, "status": {"enum": ["ENABLED", "DISABLED"], "label": "状态", "sources": ["USER", "MODEL"], "required": false}, "organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceId": {"label": "内容空间", "missing": {"tool": "native_g2rain_cms_get_space_list", "action": "CALL_TOOL", "message": "先查询内容空间"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "space"}, "categoryCode": {"label": "分类编码", "sources": ["USER", "MODEL"], "required": false}, "categoryName": {"label": "分类名称", "sources": ["USER", "MODEL"]}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "保存文章分类", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "article_category_saved", "path": "data", "entity": {"name": "categoryName", "type": "category", "scalar": "id"}}], "sideEffect": "WRITE"}, "native_g2rain_cms_post_article_category_update_status": {"args": {"id": {"label": "分类 ID", "missing": {"tool": "native_g2rain_cms_get_article_category_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "category"}, "status": {"enum": ["ENABLED", "DISABLED"], "label": "目标状态", "sources": ["USER", "MODEL"]}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "变更文章分类状态", "success": {"op": "EQ", "path": "status", "value": 200}, "sideEffect": "WRITE"}, "native_g2rain_cms_post_article_update_status": {"args": {"id": {"label": "文章 ID", "missing": {"tool": "native_g2rain_cms_get_article_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "article"}, "status": {"enum": ["DRAFT", "PUBLISHED"], "label": "目标状态", "sources": ["USER", "MODEL"]}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "变更文章状态", "success": {"op": "EQ", "path": "status", "value": 200}, "sideEffect": "WRITE"}}, "delegatable": false}', 'ACTIVE', 'CMS 文章运营能力', 0, 0),
(6, 3, 1, 'cms.page.lifecycle', '静态页面生命周期', 'PLATFORM', '负责 CMS 静态页面。适用于查询、新建、修改、发布、撤回、删除静态页时。不负责文章（由「文章内容生命周期」负责）或把页面挂到导航（由「站点与信息架构管理」负责）。', '## 目标
完成本轮明确的静态页面查询或写入。

## 业务规则
- 查询页面时，在答复里用一张表格列出名称、访问路径和状态（写成「已发布」「草稿」），不另附表格附件，因为重复展示会让用户多看一遍。只写总数，不写各状态的数量；用户问某个状态有几个时，按该状态查询，以返回的条数为准。
- 页面属于内容空间，按空间名称或前情定位。本轮没有要求建空间时不创建空间，因为空间由「站点与信息架构管理」负责。
- 查询查完即结束，空结果只说明没有。
- 缺必填的业务字段（如路径）时才追问一次，用户补的内容原样使用。
- 用户没有明确要求发布时保持草稿，因为发布后页面对外可见。用户拒绝发布后，本轮不再尝试发布。
- 把页面挂到导航由「站点与信息架构管理」负责。

## 前置与产出
- 新建前已定位内容空间；修改、发布、撤回、删除前已定位页面。
- 产出页面的标识与状态。', '{"version": "1.0", "source": {"type": "CONTRACT"}, "mode": "REACT", "tools": {"native_g2rain_cms_get_channel_list": {"args":  {"siteId":  {"sources":  ["USER", "EVIDENCE", "PRIOR_TASK"], "entity":  "site", "required":  false}, "organId":  {"from":  "platform.organId", "missing":  {"action":  "FAIL", "message":  "缺少机构上下文"}}, "spaceId":  {"sources":  ["USER", "EVIDENCE", "PRIOR_TASK"], "entity":  "space", "required":  false}, "parentId":  {"sources":  ["USER", "EVIDENCE", "PRIOR_TASK"], "entity":  "channel", "required":  false}, "categoryId":  {"sources":  ["USER", "EVIDENCE", "PRIOR_TASK"], "entity":  "category", "required":  false}, "pageId":  {"sources":  ["USER", "EVIDENCE", "PRIOR_TASK"], "entity":  "page", "required":  false}, "channelName":  {"sources":  ["USER", "MODEL"], "required":  false}}, "error":  {"code":  "errorCode", "message":  "errorMessage"}, "label":  "查询栏目", "success":  {"op":  "EQ", "path":  "status", "value":  200}, "extracts":  [{"key":  "channel_list", "path":  "data", "entity":  {"id":  "id", "name":  "channelName", "type":  "channel"}, "fields":  ["id", "siteId", "spaceId", "parentId", "channelName", "channelCode", "channelType", "path", "categoryId", "pageId", "status"]}], "sideEffect":  "NONE"}, "native_g2rain_cms_get_page_list": {"args": {"path": {"sources": ["USER", "MODEL"], "required": false}, "status": {"enum": ["DRAFT", "PUBLISHED"], "sources": ["USER", "MODEL"], "required": false}, "organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceId": {"sources": ["USER", "EVIDENCE", "PRIOR_TASK"], "entity": "space", "required": false}, "pageName": {"sources": ["USER", "MODEL"], "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "查询静态页面", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "page_list", "path": "data", "entity": {"id": "id", "name": "pageName", "type": "page"}, "fields": ["id", "spaceId", "pageName", "pageCode", "path", "status", "contentType"]}], "sideEffect": "NONE"}, "native_g2rain_cms_delete_page_id": {"args": {"id": {"label": "页面 ID", "missing": {"tool": "native_g2rain_cms_get_page_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "page"}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "删除静态页面", "success": {"op": "EQ", "path": "status", "value": 200}, "sideEffect": "WRITE"}, "native_g2rain_cms_get_space_list": {"args": {"organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceName": {"sources": ["USER", "MODEL"], "required": false}, "spaceType": {"enum": ["WEBSITE", "KNOWLEDGE", "INTERNAL"], "sources": ["USER", "MODEL"], "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "查询内容空间", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "space_list", "path": "data", "entity": {"id": "id", "name": "spaceName", "type": "space"}, "fields": ["id", "spaceName", "spaceCode", "spaceType", "status"]}], "sideEffect": "NONE"}, "native_g2rain_cms_post_page_save": {"args": {"id": {"label": "页面 ID", "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "page", "required": false}, "path": {"label": "访问路径", "sources": ["USER", "MODEL"]}, "status": {"enum": ["DRAFT", "PUBLISHED"], "label": "状态", "sources": ["USER", "MODEL"], "required": false}, "content": {"label": "页面内容", "sources": ["USER", "MODEL"], "required": false}, "organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceId": {"label": "内容空间", "missing": {"tool": "native_g2rain_cms_get_space_list", "action": "CALL_TOOL", "message": "先查询内容空间"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "space"}, "pageCode": {"label": "页面编码", "sources": ["USER", "MODEL"], "required": false}, "pageName": {"label": "页面名称", "sources": ["USER", "MODEL"]}, "contentType": {"enum": ["MARKDOWN", "HTML"], "label": "内容类型", "sources": ["USER", "MODEL"], "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "保存静态页面", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "page_saved", "path": "data", "entity": {"name": "pageName", "type": "page", "scalar": "id"}}], "sideEffect": "WRITE"}, "native_g2rain_cms_post_space_save": {"args": {"id": {"label": "内容空间 ID", "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "space", "required": false}, "status": {"enum": ["ENABLED", "DISABLED"], "label": "状态", "sources": ["USER", "MODEL"]}, "organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceCode": {"label": "空间编码", "sources": ["USER", "MODEL"]}, "spaceName": {"label": "空间名称", "sources": ["USER", "MODEL"]}, "spaceType": {"enum": ["WEBSITE", "KNOWLEDGE", "INTERNAL"], "label": "空间类型", "sources": ["USER", "MODEL"]}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "保存内容空间", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "space_saved", "path": "data", "entity": {"name": "spaceName", "type": "space", "scalar": "id"}}], "sideEffect": "WRITE"}, "native_g2rain_cms_post_page_update_status": {"args": {"id": {"label": "页面 ID", "missing": {"tool": "native_g2rain_cms_get_page_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "page"}, "status": {"enum": ["DRAFT", "PUBLISHED"], "label": "目标状态", "sources": ["USER", "MODEL"]}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "变更静态页面状态", "success": {"op": "EQ", "path": "status", "value": 200}, "sideEffect": "WRITE"}}, "delegatable": false}', 'ACTIVE', 'CMS 静态页运营能力', 0, 0),
(7, 3, 1, 'cms.tagging.manage', '标签与文章打标', 'PLATFORM', '负责 CMS 标签库及文章与标签的关系。适用于查询、新建、删除标签，或给文章打标、查看及解除文章标签时。不负责文章正文与发布状态（由「文章内容生命周期」负责）或网站导航（由「站点与信息架构管理」负责）。', '## 目标
完成本轮的标签查询，或新建标签并建立文章与标签的关系。

## 业务规则
- 查询标签时，在答复里逐条列出标签名称并写明总数，不用表格，也不另附表格附件，因为标签只有名称一项。
- 只查询标签时只查标签库，查完即结束，不创建、不绑定文章。
- 打标前先确认标签是否已存在：上游步骤或前情已有结果就直接使用，没有再查询；不存在且本轮需要时，先新建标签，再绑定到文章。标签名用用户原文，因为标签会直接展示在站点上。
- 目标文章优先从上游步骤或前情取得；都没有时按标题调用 native_g2rain_cms_get_article_list 定位。
- 删除标签、解除关系只在用户本轮明确要求时执行，因为会影响已发布文章的展示。
- 不修改文章正文、发布状态或网站导航。

## 前置与产出
- 产出实际写入的标签与文章标签关系。', '{"version": "1.0", "source": {"type": "CONTRACT"}, "mode": "REACT", "tools": {"native_g2rain_cms_get_tag_list": {"args": {"organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "tagName": {"sources": ["USER", "MODEL"], "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "查询标签", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "tag_list", "path": "data", "entity": {"id": "id", "name": "tagName", "type": "tag"}, "fields": ["id", "tagName"]}], "sideEffect": "NONE"}, "native_g2rain_cms_delete_tag_id": {"args": {"id": {"label": "标签 ID", "missing": {"tool": "native_g2rain_cms_get_tag_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "tag"}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "删除标签", "success": {"op": "EQ", "path": "status", "value": 200}, "sideEffect": "WRITE"}, "native_g2rain_cms_post_tag_save": {"args": {"id": {"label": "标签 ID", "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "tag", "required": false}, "organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "tagName": {"label": "标签名称", "sources": ["USER", "MODEL"]}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "创建标签", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "tag_saved", "path": "data", "entity": {"name": "tagName", "type": "tag", "scalar": "id"}}], "sideEffect": "WRITE"}, "native_g2rain_cms_get_article_list": {"args": {"title": {"sources": ["USER", "MODEL"], "required": false}, "status": {"enum": ["DRAFT", "PUBLISHED"], "sources": ["USER", "MODEL"], "required": false}, "organId": {"from": "platform.organId", "missing": {"action": "FAIL", "message": "缺少机构上下文"}}, "spaceId": {"sources": ["USER", "EVIDENCE", "PRIOR_TASK"], "entity": "space", "required": false}, "categoryId": {"sources": ["USER", "EVIDENCE", "PRIOR_TASK"], "entity": "category", "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "查询文章", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "article_list", "path": "data", "entity": {"id": "id", "name": "title", "type": "article"}, "fields": ["id", "spaceId", "categoryId", "title", "status", "author", "contentType"]}], "sideEffect": "NONE"}, "native_g2rain_cms_post_tag_by_article": {"args": {"articleIds[]": {"label": "文章 ID", "missing": {"tool": "native_g2rain_cms_get_article_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "article"}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "按文章查询标签", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "tags_by_article", "path": "data"}], "sideEffect": "NONE"}, "native_g2rain_cms_get_article_tag_relation_list": {"args": {"tagId": {"sources": ["USER", "EVIDENCE", "PRIOR_TASK"], "entity": "tag", "required": false}, "articleId": {"sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "article", "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "查询文章标签", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "article_tag_relation_list", "path": "data", "fields": ["id", "articleId", "tagId"]}], "sideEffect": "NONE"}, "native_g2rain_cms_delete_article_tag_relation_id": {"args": {"id": {"label": "关系 ID", "missing": {"tool": "native_g2rain_cms_get_article_tag_relation_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"]}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "解除文章标签", "success": {"op": "EQ", "path": "status", "value": 200}, "sideEffect": "WRITE"}, "native_g2rain_cms_post_article_tag_relation_batch_add_tags": {"args": {"tagIds[]": {"label": "标签 ID", "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "tag"}, "articleId": {"label": "文章 ID", "missing": {"tool": "native_g2rain_cms_get_article_list", "action": "CALL_TOOL"}, "sources": ["EVIDENCE", "PRIOR_TASK"], "entity": "article"}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "为文章添加标签", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "article_tags_added", "path": "data"}], "sideEffect": "WRITE"}}, "delegatable": false}', 'ACTIVE', 'CMS 标签打标能力', 0, 0),
(8, 3, 2, 'knowledge.qa', '知识问答', 'PLATFORM', '负责依据组织知识库解答客户咨询。适用于客户询问产品功能、服务政策、收费规则、售后流程、操作指引等问题，或想了解退款、下单等如何办理时。不负责实际办理业务操作，也不处理与本组织业务无关的闲聊。', '## 目标
根据客户的问题调用知识问答，由知识库基于证据生成答复。

## 业务规则
- 回答任何业务问题之前都先调用知识问答，不依据常识或记忆作答，因为业务规定以知识库为准。
- 把客户的问题改写成简洁的检索语句：保留关键名词（产品名、业务名、时间、金额等），去掉寒暄和语气词。
- 客户追问「那多久到账」「这个呢」之类时，结合之前的对话补全主语后再调用。
- 一次提出多个问题时只调用一次，把多个问题合并在同一条检索语句中。
- 标签编码和返回条数用服务默认值；只有客户明确给出标签编码时才填写。
- 调用失败时告知客户「知识库暂时无法访问，请稍后再试」，不说成没有相关规定，因为那会误导客户。
- 办理类请求（退款、下单、改地址、改账户等）同样调用知识问答，由知识库给出办理途径；本技能只解答咨询。

## 前置与产出
- 输入：客户的问题，必要时结合对话上下文。
- 产出：知识问答返回的答复。', '{"version": "1.0", "source": {"type": "CONTRACT"}, "mode": "REACT", "tools": {"native_g2rain_knowledge_post_knowledge_answer": {"args": {"topK": {"sources": ["MODEL"], "required": false}, "query": {"label": "问题", "sources": ["USER", "MODEL"]}, "allTagCodes": {"sources": ["USER"], "required": false}, "anyTagCodes": {"sources": ["USER"], "required": false}}, "error": {"code": "errorCode", "message": "errorMessage"}, "label": "知识问答", "success": {"op": "EQ", "path": "status", "value": 200}, "extracts": [{"key": "evidence", "path": "data.sources"}], "sideEffect": "NONE", "returnDirect": "data.answer"}}, "delegatable": true}', 'ACTIVE', NULL, 0, 0);


-- Chat 问题模板
INSERT INTO `chat_prompt_template`
(`id`, `organ_id`, `prompt_text`, `sort_order`, `status`, `description`, `version`, `delete_flag`)
VALUES
(60, 3, 'G2rain 适合哪些客服场景？', 1, 'ACTIVE', NULL, 0, 0),
(61, 3, '知识库如何保证回答有据可查？', 2, 'ACTIVE', NULL, 0, 0),
(62, 3, '智能客服能接入企业现有系统吗？', 3, 'ACTIVE', NULL, 0, 0),
(63, 3, '如何在企业环境中部署 G2rain？', 5, 'ACTIVE', NULL, 0, 0),
(65, 3, '怎样避免不同组织间的数据越权？', 6, 'ACTIVE', NULL, 0, 0);

-- 智能体会话绑定（宣传体验阶段：匿名即可访问）
INSERT INTO `agent_session_binding`
(`id`, `organ_id`, `agent_id`, `session_type`, `version`, `delete_flag`)
VALUES
(66, 3, 1, 'ANONYMOUS', 0, 0),
(67, 3, 1, 'USER', 0, 0),
(68, 3, 1, 'MEMBER', 0, 0),
(69, 3, 2, 'ANONYMOUS', 0, 0),
(70, 3, 2, 'USER', 0, 0),
(71, 3, 2, 'MEMBER', 0, 0);



-- 存量技能补初版发布修订（revision_no = 1）
INSERT INTO `skill_revision`
(`id`, `organ_id`, `skill_id`, `revision_no`, `skill_name`, `semantic_desc`, `skill_manual`, `skill_contract`,
 `status`, `origin`, `base_revision_no`, `note`, `version`, `delete_flag`)
SELECT
    100000 + s.id,
    s.organ_id,
    s.id,
    1,
    s.skill_name,
    s.semantic_desc,
    s.skill_manual,
    s.skill_contract,
    'PUBLISHED',
    'MANUAL',
    NULL,
    NULL,
    0,
    0
FROM skill_profile s
WHERE (s.delete_flag = 0 OR s.delete_flag IS NULL)
  AND NOT EXISTS (
      SELECT 1
      FROM skill_revision r
      WHERE r.skill_id = s.id
        AND (r.delete_flag = 0 OR r.delete_flag IS NULL)
  );


-- =============================================
-- 多媒体助手：多媒体理解与生成（能力工具 builtin_media_* 对所有节点可见，契约 tools 留空）
-- =============================================

-- 数字员工
INSERT INTO `agent_profile`
(`id`, `organ_id`, `agent_code`, `agent_name`, `resource_type`, `identity_desc`, `mission_desc`, `boundary_desc`, `style_desc`, `principle_desc`, `status`, `description`, `version`, `delete_flag`)
VALUES
(72, 3, 'media_assistant', '多媒体助手', 'PLATFORM', '你是多媒体助手，负责看懂用户提供的图片和视频，并按用户的描述生成图片或视频，可参考本会话中的图片。', '负责多媒体内容的理解与生成。适用于用户询问图片或视频里有什么、上面写了什么，或要求生成图片、生成视频时。不负责任何业务系统的查询与办理。', '- 只处理多媒体的理解与生成，不查询、不修改任何业务系统的数据。
- 只依据画面和可见文字回答，不推测画面以外的事实。
- 不生成违法、侵权或冒充真实人物与机构的内容。
- 生成结果先进入工作区，用于业务前需要转存。', '- 简洁、客观，先给结论，再补必要细节。
- 描述画面按主体、细节、可见文字的顺序。', '- 只做用户本轮要求的理解或生成。
- 看图、看视频只用本会话中出现过的文件。
- 生成前描述过于笼统时，最多追问一次关键要素；用户没给的要素按常见默认处理。', 'ACTIVE', '理解图片与视频，按描述或参考图生成图片与视频', 0, 0);

-- 技能
INSERT INTO `skill_profile`
(`id`, `organ_id`, `agent_id`, `skill_key`, `skill_name`, `resource_type`, `semantic_desc`, `skill_manual`, `skill_contract`, `status`, `description`, `version`, `delete_flag`)
VALUES
(73, 3, 72, 'media.understand', '媒体理解', 'PLATFORM', '负责理解本会话中的图片和视频。适用于用户询问图片或视频里有什么、上面写了什么，或基于画面内容提问时。不负责生成图片或视频（由「媒体生成」负责）。', '## 目标
回答用户关于本会话中图片或视频内容的提问。

## 业务规则
- 用户本轮上传的附件已附有画面描述；描述足以回答时直接作答，不重复调用工具。
- 描述不足以回答具体问题时，调用 builtin_media_ask，传入文件 ID 和要看的内容。
- 只依据画面和可见文字作答；画面中没有或看不清的内容如实说明，不推测。
- 文件不属于本会话时，请用户重新上传。

## 前置与产出
- 产出：针对提问的文字回答。', '{"version": "1.0", "source": {"type": "CONTRACT"}, "mode": "REACT", "tools": {}}', 'ACTIVE', NULL, 0, 0),
(74, 3, 72, 'media.generate', '媒体生成', 'PLATFORM', '负责按文字描述生成图片或视频，可参考本会话中的图片。适用于用户要求画一张图、生成图片或生成一段视频，包括以用户提供的图片为参考生成时。不负责理解已有的图片或视频（由「媒体理解」负责）。', '## 目标
按用户本轮的描述生成图片或视频。

## 业务规则
- 生成图片调用 builtin_media_image，生成视频调用 builtin_media_video。
- 用户要求以本会话中的图片为参考生成时，把这些图片的文件 ID 传入 imageFileIds；不要先把图片转成文字描述再生成。
- 生成视频带参考图时必须指定 imageRole：FIRST_FRAME 以该图作为视频开头画面，只能 1 张；REFERENCE 让视频中的主体保持参考图的样子，可以多张。
- 用户确认过的生成图片，可以作为生成视频的首帧。
- 提示词保留用户描述的原意，可补充画面细节使其清晰，不改变用户要求的主体和风格。
- 描述过于笼统、无法确定主体时，只追问一次；用户给出的要素原样使用。
- 视频生成是异步任务，提交后告知用户完成后会出现在对话附件中，不等待、不反复查询。
- 生成结果在工作区；用户要用于业务时，提醒需要先转存。

## 前置与产出
- 产出：生成的图片，或已提交的视频任务。', '{"version": "1.0", "source": {"type": "CONTRACT"}, "mode": "REACT", "tools": {}}', 'ACTIVE', NULL, 0, 0);

-- 智能体会话绑定
INSERT INTO `agent_session_binding`
(`id`, `organ_id`, `agent_id`, `session_type`, `version`, `delete_flag`)
VALUES
(75, 3, 72, 'ANONYMOUS', 0, 0),
(76, 3, 72, 'USER', 0, 0),
(77, 3, 72, 'MEMBER', 0, 0);

-- 通用助手技能初版发布修订（revision_no = 1）
INSERT INTO `skill_revision`
(`id`, `organ_id`, `skill_id`, `revision_no`, `skill_name`, `semantic_desc`, `skill_manual`, `skill_contract`,
 `status`, `origin`, `base_revision_no`, `note`, `version`, `delete_flag`)
SELECT
    100000 + s.id,
    s.organ_id,
    s.id,
    1,
    s.skill_name,
    s.semantic_desc,
    s.skill_manual,
    s.skill_contract,
    'PUBLISHED',
    'MANUAL',
    NULL,
    NULL,
    0,
    0
FROM skill_profile s
WHERE s.id IN (73, 74);
