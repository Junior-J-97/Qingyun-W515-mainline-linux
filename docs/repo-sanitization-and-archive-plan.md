# 仓库脱敏清单与开源归档结构草案

> 只读扫描结果来源：`audit/raw_scan.txt`（2026-12-22 01:33，扫描范围 `<WORKSPACE>`、`/home/w515user/W515_Project_1`、`/home/w515user/OpenCode_Project_1`，以及 `<LIBVIRT_IMAGES>` 顶层）
> 本文件不包含任何私钥/密码/token 明文；只列路径和处置策略。

## 1. 扫描总览

### 1.1 体量最大项（必须排除出开源仓库）

| 大小 | 路径 | 性质 / 处置 |
|---|---|---|
| 3.65 GB | `<WORKSPACE>/win10-re-work/sources/install.wim` | Microsoft Windows 安装镜像，版权/许可禁止归档；移出发布范围 |
| 15 GB / 12 GB | `<LIBVIRT_IMAGES>/win10-ltsc-arm64.qcow2` / `win10-ltsc-arm64.clean-base.qcow2` | 含 Windows 系统与个人虚拟磁盘；绝对不归档、不上传 |
| 837 MB | `<LIBVIRT_IMAGES>/virtio-win.iso` | 第三方驱动 ISO；仅保留下载来源校验信息，不塞入源码仓库 |
| 314 MB | `/home/w515user/W515_Project_1/ref_liuwang97/linux-l410-l410-6.18.zip` | 第三方参考源码包；保留来源说明，不入库（由上游来源替代） |
| 259 MB | `/home/w515user/W515_Project_1/Linux_kernel_6.18_LTS_Qingyun_L410_Kirin_990_source_code/linux-l410-6.18.54-l410.2.tar.gz` | L410 源码包；推荐以 git submodule/下载脚本引用，不入库 |
| 155 MB / 154 MB | `kernel-build-6.18-lts/linux-6.18.68.tar.xz` / `linux-6.18.54.tar.xz` | 上游 kernel 源码压缩包；通过 Makefile 下载，不入库 |
| 57 MB ×3 | 各源码树的 `vmlinux.o` | 构建产物；`.gitignore` 排除 |
| 约 6.6 GB | `kernel-build-6.18-lts/` 整个构建/备份目录 | 构建产物/重复源码/日志；只导出 patches、configs、scripts、fixups |
| 约 3.5 GB | `win10-re-work/`（含 extracted PE、iso_boot、symbols/*.pdb） | 提取的 Windows PE/PDB/WIM 全部为 Microsoft 版权文件，禁止归档；仅保留本任务生成的脚本/说明（脱敏后） |
| 约 2.8 GB | `hi1103-sdio-work/` | 含工作源码/构建产物；仅按需导出自研 draft 与 patch，排除源码副本和 object |
| 约 1.7–1.5 GB | `linux-l410-6.18.54-l410.2/`、`w515-build/` | 含大量构建产物、历史副本；仅同步自研 `w515/` DT fixups、configs、脚本与补丁 |

### 1.2 敏感/版权路径（文件名扫描命中，需人工复核）

- **上游内核测试用密钥（非本机私钥，但不应随归档扩散）**：
  - `.../tools/testing/selftests/sgx/sign_key.pem`
  - `.../tools/testing/selftests/ovpn/data64.key`
  - 扫描在多个 kernel 源码副本命中；整个上游源码树不入库即可避免。
- **本机/第三方闭源固件与厂商文件**：
  - `.../l410/firmware/hisilicon/kirin990-usb31phy.bin`（Combo PHY 固件，厂商许可不明；归档前需确认许可，默认排除）
  - `.../l410/dt/l410-firmware.dts`、`w515/dt/w515-firmware.dts`（原厂导出 DT，可能包含厂商专有硬件描述；建议只保留自己编写的 `w515/dt/fixups.d/*.dtsi`，原厂 DT 作为外部输入由用户自备）
  - `w515-ref/w515-stock-4.19.config`、`w515-pguv-stock.dts`、原厂 4.19 `vmlinuz`/`initrd`（不在项目目录内但同属禁归档/禁分发项）
- **私密/个人信息类**：
  - `/home/w515user/.ssh/`（私钥/known_hosts；绝不在工程归档内）
  - `/home/w515user/.bash_history`（约 96KB，含命令历史/路径；严禁归档）
  - `HANDOVER.md`（430KB，含本机用户名 `w515user`、主机名、局域网 IP、MAC、设备序列号、实验记录、Windows/VM 细节）→ 开源前需单独脱敏或只发布摘要版；本地/远端副本不要直接放入公开仓库
  - `.config` / `clash-verge-rev` 备份（订阅/代理配置）不在扫描项目目录内，但任何全量打包脚本必须显式排除 `/home/w515user/.config`、`/home/w515user/.local`、`/home/w515user/.bash_history`
  - `waydroid.cfg` 中 `waydroid.host.user=w515user`、`/home/w515user/...` 路径：发布样例配置时改为通用 `$USER`/`/home/user`
- **Windows/微软符号与二进制**：
  - `win10-re-work/extracted/wim/*`（`bootmgfw.efi`、`winload.efi`、`ntoskrnl.exe`、`hal.dll`、`acpi.sys`、`pci.sys`）
  - `win10-re-work/iso_boot/*`、`win10-re-work/sources/install.wim`
  - `win10-re-work/symbols/ntkrnlmp.pdb`、`ntkrnlmp_B.pdb`
  - 以上全部禁止进入开源仓库；分析文档中可保留 RVA/符号名/哈希摘要，不得附带 PE/PDB 文件本体。
- **凭据类内容扫描结果**：
  - 对项目目录文本的 `credential=<REDACTED> ... PRIVATE KEY`/`<REDACTED_SS_URL>` 等正则扫描命中的均为**上游 Linux 内核源码中的正常变量/测试文件**（例如 `efi_secret.c`、`nvme/auth.c`、`sign_key.pem`、`udpclash.c` 等），未在自研脚本/DT 中发现明文凭据；
  - **仍需在发布前对自研脚本、unit 文件、CI YAML、笔记做二次人工复核**，并禁止提交 `.env`、`qemu` 日志中的 MAC/IP（当前日志确有局域网 IP `192.0.2.10`/主机名 `w515-host`）。

## 2. 建议的开源仓库边界（只纳入可再分发自研内容）

保留/导出：
- `kernel/patches/`：自研 patch（Stage 相关驱动补丁 + 本次草案）
- `kernel/configs/`：`w515/configs/*`（自研配置，不含原厂敏感配置）
- `kernel/dts/fixups/`：`w515/dt/fixups.d/*.dtsi`（自研 DT 覆盖）
- `scripts/`：构建脚本、部署脚本（脱敏并去除本机绝对路径/用户名/密钥）
- `docs/`：硬件适配说明、已知问题、贡献指南（脱敏版）
- `iso/`：ISO 构建脚本与配置（不含固件/Windows/厂商二进制）
- `tools/`：`overnight_lab` 中可复用测试脚本（清理日志/绝对路径后）

明确排除：
- 所有 `*.qcow2`、`*.raw`、`*.img`、`*.wim`、`*.iso`、`*.pdb`、`*.efi`、`*.exe`、`*.dll`、`*.sys`
- 所有 `*.o`、`*.a`、`*.ko`、`*.cmd`、`vmlinux*`、`System.map`、`Image`、`*.dtb`、`*.tar.*`、`*.zip`、`*.xz`
- `kernel-build-6.18-lts/{backups,staging*,l410_base,pure_6.18.54,logs}`、`hi1103-sdio-work` 整目录、`win10-re-work` 整目录
- 任何 `.ssh`、`.bash_history`、`.config`、`clash*`、个人目录、`<LIBVIRT_IMAGES>/HANDOVER.md*`（脱敏版另放）
- 第三方版权文件：原厂 DTS/闭源驱动/固件、`virtio-win.iso`、Windows PE/PDB/WIM、签名/测试 key

## 3. 脱敏操作清单（归档前逐项执行）

1. 使用白名单导出（不要对整个 `<WORKSPACE>` 直接 `git add .`）；
2. 对导出文本（`.md/.sh/.c/.h/.dtsi/.patch/.conf`）执行正则替换：
   - `w515user` → `<user>`（或贡献者约定名）
   - `/home/w515user/`、`<WORKSPACE>/` → `/path/to/...` 或 `${WORKDIR}`
   - `w515-host`、`192.0.2.10`、`192.0.2.11`、MAC `<MAC>` → 占位符
   - 任何 `key`/`token`/`password` 行先人工检查
3. 对大文件执行 `git check-ignore` 与 `git rev-list --objects --all | git cat-file --batch-check` 体积检查，确认无 >5MB 未预期对象；
4. 生成 `SHA256SUMS`（只含可分发文件）/`NOTICE`/`THIRD_PARTY_LICENSES.md`，注明 kernel 6.18 为 GPL-2.0、DTS fixups GPL-2.0、QEMU 补丁 GPL-2.0；
5. 首次公开前用干净 clone 运行 `git grep -iE 'password|token|secret|BEGIN .*PRIVATE KEY|w515user|192\\.168\\.'`，必须零敏感命中；
6. 联系信息/Co-Authored-By 使用公开邮箱，不写入个人住址/设备序列号。

## 4. 推荐归档结构

```text
w515-linux-arm64/
├── README.md
├── LICENSE                         # GPL-2.0（或项目总许可）
├── NOTICE / THIRD_PARTY_LICENSES.md
├── docs/
│   ├── hardware-support.md
│   ├── build-and-boot.md
│   └── known-issues.md
├── kernel/
│   ├── README.md                   # 说明基于 upstream 6.18.68 + 自研补丁
│   ├── patches/                    # 自研 patch 序列 + series 文件
│   ├── configs/                    # w515 config fragments
│   └── dts/fixups.d/               # 自研 DT 覆盖
├── scripts/
│   ├── build-kernel.sh             # 脱敏、独立输出目录
│   ├── deploy-grub.sh              # 带红线检查与备份
│   └── check-golden.sh
├── iso/
│   ├── build-debian-arm64-iso.sh   # 草案
│   └── profiles/
└── tests/
    └── qemu-its4k/                 # 仅 QEMU 补丁/脚本，不含 Windows/PDB
```

## 5. 备注

- `overnight_lab_20261222/` 本身包含本次实验日志、符号/Windows 提取物引用和带 IP 的测试记录；**不要整体推送公开仓库**，仅按上述白名单复制脱敏后的补丁/脚本/文档。
- `HANDOVER.md` 建议保留为本地内部文档（可继续在私有 backup 同步），另写精简版 `docs/project-history.md` 对外发布。
