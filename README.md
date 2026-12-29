# 多账号管家（clean-multi）

多平台 AI 账号管理工具：多账号隔离登录、代理池、多端同步、内置大脑与多 AI 协同。基于开源项目 [ldjx7/multi-agent-account-manager（叠号）](https://github.com/ldjx7/multi-agent-account-manager) 裁剪精简而来，遵循 **Apache-2.0** 许可证（见 [LICENSE](LICENSE)）。

## 功能介绍

- **多账号管理**：Muse、Hark、Cue·Manus、小豆·豆包、ChatGPT·Dot、Gemini、Instinct、Grok Bot 等平台账号隔离登录（官方网页登录 / Cookie 导入）、备注、额度查看、一键切换，互不串号。
- **代理池**：订阅导入（Clash YAML / URI / sing-box JSON）、并发测速（延迟按 TCP 口径显示）、每账号固定节点、自动分配账号故障自动切换、恢复切回。Reality 节点参数完整透传（flow / SNI / public-key / short-id / fingerprint），节点域名用 DoH 解析避免本地 DNS 污染。
- **多端同步**：配置与账号端到端加密同步，服务端只存密文。默认使用同步服务 https://sync.4k51.com，也可切换其他自建服务器（见下）。
- **内置大脑 / 电脑控制**：接入自定义 OpenAI 兼容 API 作为大脑，支持工具调用与截图识图控制本机电脑。
- **多 AI 协同**：群聊多账号共同讨论；内置大脑可分派任务给各 AI 账号并汇总结果。

## 与原版的区别

- 删除赞助广告、福利活动、公告中心、特别感谢、一键群发、微信/QQ 机器人、笔记本、创作/多屏工作台等入口。
- 停用云端配置拉取与轮询、**热更新（远程 JS 下发）**、遥测自动上报，后端入口恒禁用，无环境变量后门。
- 性能优化：启动不等待网络、后台零轮询、代理测速并发+缓存、健康检查限并发、订阅增量更新不阻塞界面。
- 安全清理：同步不再上报硬件 ID/主机名（改随机 UUID）、订阅拉取始终校验证书、同步口令下限 12 位。
- 应用名「多账号管家」、identifier `com.cleanmulti.app`，与原版数据目录隔离，需重新登录或导入账号。

## 支持平台

- Windows（NSIS 安装包）
- Android（APK）
- 源码基于 Tauri 2，macOS / iOS 暂未提供安装包。

## 下载安装

到 [Releases](https://github.com/977837044/clean-multi/releases) 下载最新版 Windows 安装包（`clean-multi_<版本>_x64-setup.exe`），双击安装即可。Android APK 见 Release 说明。

> 安装后数据与原版叠号分开：账号重新登录，或在同步设置里登录同一同步账号导入。原版确认好用前建议保留。

## 同步说明

同步设置里二选一切换：

- **默认云同步**：使用 https://sync.4k51.com，注册/登录账号后开启实时同步，端到端加密，服务端只存密文。
- **自建服务器**：填写自己部署的同步服务地址（Docker 或 Cloudflare Worker 版 diehao-sync-server），注册或登录后同步。发布版不预填任何私人地址。

另支持 WebDAV 与局域网二维码同步。

## 代理使用说明

1. 在代理池添加订阅链接，更新订阅后测速。
2. 给账号绑定固定节点（手动指定节点严格不换 IP；自动分配的账号故障时自动切换）。
3. 软件内代理开启后，外部代理软件（如 v2rayN）请关闭系统代理，避免双层代理叠加变慢。
4. 内置大脑等国内 API 接口建议直连，不要走国外代理节点。

## 免责与风险提示

- 本项目为第三方客户端，会在本机保存各平台账号的登录状态（Cookie/Token）。请只在自己的设备上使用，重要账号建议同时保留官方 App/网页登录。
- 多账号同 IP、IP 频繁跳变、Cookie 跨设备导入、批量群发等行为可能触发平台风控甚至封号，风险自担；建议每账号固定独立代理节点，避免批量自动化操作。
- 同步数据端到端加密，加密口令丢失将无法解密恢复，请妥善保管。
- 本软件按「现状」提供，不对使用后果作任何保证。

## 开源致谢与 LICENSE

本项目基于 [ldjx7/multi-agent-account-manager](https://github.com/ldjx7/multi-agent-account-manager)（叠号）裁剪修改，感谢原作者的开源工作。遵循 **Apache-2.0** 许可证，完整文本见 [LICENSE](LICENSE)；修改内容见上文「与原版的区别」。
