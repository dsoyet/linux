# Dsoleaf 单用户 Authelia + Passkey

配置位于 `/home/share/.android/nix/host/aliyun/`：

- `authelia.nix`：Authelia main 实例、运行时凭据初始化、Passkey、账号文件及 SQLite。
- `default.nix`：imports 添加 `./authelia.nix`。
- `caddy.nix`：公开主页、`/auth/` 登录、`/chuang/` 受保护目录。

## 切换

```bash
cd /home/share/.android/nix
sudo nixos-rebuild switch --flake .#aliyun
systemctl status authelia-main caddy --no-pager
```

配置求值已通过，Authelia 4.39.20 和 Caddy 的配置及回环端口集成测试已通过。未执行完整系统构建或系统切换。

第一次切换自动创建三个随机密钥、单用户文件和初始密码文件。重复切换不覆盖已有凭据或数据库。

## 第一次登录

1. 打开 `https://dsoleaf.top/auth/`。
2. 用户名：`share`。网站账号与 SSH、CTP 账号密码无关。
3. 在 SSH 终端读取随机初始密码：

   ```bash
   sudo cat /var/lib/dsoleaf-auth/initial-password.txt
   ```

4. 使用初始密码登录，直接打开 `https://dsoleaf.top/auth/settings/two-factor-authentication`，在 **WebAuthn Credentials** 中添加 Passkey。登录后默认跳转的是 Chuang 占位页，该页没有账户设置。
5. 注册时需要验证身份。当前配置将通知写到私有文件，不会真的发送邮件：

   ```bash
   sudo tail -n 50 /var/lib/authelia-main/notifications.txt
   ```

   读取本次通知中的验证码或验证链接，在同一个浏览器完成验证，再使用 Windows Hello、手机或安全密钥注册。账号邮件字段沿用现有 Caddy 联系邮箱，仅作为本地通知收件身份。

6. 退出后验证 Passkey 登录。建议注册备用设备或保留初始密码在密码管理器中。

Passkey 只能由用户在浏览器里完成注册；配置服务不会替用户生成设备里的通行密钥。

## 路径行为

- `/` 和其他静态页面：保持公开。
- `/auth`：跳转到 `/auth/`；Authelia 仅监听 `127.0.0.1:9091`，不新增公网端口。
- `/chuang`：跳转到 `/chuang/`。
- `/chuang/*`：先认证。浏览器页面跳转登录，JSON API/实时连接未登录返回 401。
- `/chuang/security-check/`：独立的强化验证路径，要求 `two_factor`；不会改变普通工作台的 `one_factor`。4.39.20 只有 Authorizer 中存在 MFA 策略才向设置页返回可用的 WebAuthn 注册方式，所以保留这条专用安全检查规则，并放在普通规则之前。
- 登录后访问 `/chuang/`：目前返回 503 占位说明，表示 Windows 后台尚未接入；不是登录失败。

以后只替换 Caddy 受保护 route 中的 `respond` 为受控网络上的 Windows Web 服务代理，保留认证步骤。前端/API 的路径前缀适配需随业务服务接入一起完成。

使用 `one_factor` 策略允许普通 Passkey 直接登录，并保留密码登录作为初次注册及恢复入口。没有启用实验性的 Passkey 双因素判定。

## 文件与恢复

- `/var/lib/authelia-main/users.yml`：单个账号及 Argon2id 哈希。
- `/var/lib/authelia-main/db.sqlite3`：注册设备及认证状态。
- `/var/lib/authelia-main/{jwt-secret,session-secret,storage-key}`：运行时密钥。
- `/var/lib/authelia-main/notifications.txt`：私有验证通知。
- `/var/lib/dsoleaf-auth/initial-password.txt`：root 专用初始密码。

以上均不在网站根目录，也不放入 Nix store。备份数据库时应停服务或使用 SQLite 一致性备份；同时保留用户文件和密钥，特别是 storage-key。只恢复数据库但丢失加密密钥可能无法读取原有数据。

配置修改前备份目录：`/home/share/.local/state/dsoleaf-backups/20261017-052211-authelia-config/`。

若需恢复本次配置，可恢复该目录中的 `default.nix`、`caddy.nix` 再切换；或使用 NixOS 上一个 generation。不要删除认证数据来排查普通服务错误。
