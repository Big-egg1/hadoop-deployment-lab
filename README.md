# Hadoop 三节点集群搭建与运维实践

[技术报告](report/技术报告.md) · [离线阅读版](report/技术报告.html) · [过程证据](evidence/) · [集群配置](conf/) · [控制脚本](lab.ps1)

直接双击 `report/技术报告.html` 可离线查看图文。课程要求的正式报告是同目录下的 Markdown 文件，交付时保留同级 evidence 目录。使用 PowerShell 7.4 以上执行 `./tests/audit.ps1` 可离线核对配置、作业输出、故障恢复记录及报告插图。如改动 Markdown，运行 `./scripts/report.ps1` 更新阅读版。

在一台 Windows 电脑上运行 QEMU 和 Alpine Linux。用 Linux 网络、主机名、进程和挂载命名空间创建三个容器节点，各自运行 OpenSSH、DataNode、NodeManager。Hadoop 以普通用户 `hadoop` 运行。三节点共享客户机内核、时钟和只供读取的程序文件，块存储分目录隔离。该实验可以验证进程和节点故障，不能承受宿主机关机。未使用 Docker、Ambari 或双 NameNode HA。

|节点|地址|附加角色|查看入口（启动转发后）|
|---|---|---|---|
|hadoop01|10.77.0.11|NameNode、客户端|[HDFS](http://127.0.0.1:29870/dfshealth.html)|
|hadoop02|10.77.0.12|SecondaryNameNode|[检查点](http://127.0.0.1:29868/)|
|hadoop03|10.77.0.13|ResourceManager|[YARN](http://127.0.0.1:28088/cluster)|

## Windows 复现

使用 Windows x64、PowerShell 7.4 以上、Git for Windows（含 usr/bin/ssh.exe）、OpenSSH 的 ssh-keygen、Node.js 22 以上、系统 tar 和 curl。首次解包使用默认安装路径的 Bandizip 控制台。建议物理内存 16 GB，预留 8 GB 可用内存与 5 GB 磁盘。客户机采用 TCG 软件模拟，分配 4 核、6500 MiB。基础软件为 Alpine 3.21、OpenJDK 11.0.30 和 Apache Hadoop 3.3.6。

在项目根目录用 pwsh 按顺序运行。首次准备需联网，已有完整缓存时会复核哈希。若集群正在运行，从 status 开始。每个命令在上一步成功后执行。

```powershell
./lab.ps1 prepare
./lab.ps1 boot
./lab.ps1 deploy
./lab.ps1 start
./lab.ps1 inspect
./lab.ps1 verify
```

另开终端运行 `./lab.ps1 web`，保持窗口打开。访问表中页面，按 Ctrl+C 仅结束转发。端口 22391 供本机 SSH 管理。Web UI 内部链接可能指向客户机主机名，通过表内对应入口访问。首次启动需要数分钟，WordCount 在软件模拟器上也需要数分钟。

1. **检查环境**。运行 `./lab.ps1 status`。确认三个地址不同、时间同源、主节点免密登录三台，JPS 中有 3 个 DataNode、3 个 NodeManager 和表中的 3 个附加守护进程。
2. **检查配置**。inspect 输出三台机器实际读取文件的摘要和参数。调整节点时只编辑 [conf/hosts](conf/hosts)，每行一个地址和一个短主机名，使用同一 10.x.x.0/24 网段的三个不同地址，保留 .1 网关，避开 10.0.2.0/24。行序对应表中角色。更改拓扑后从全新客户机部署。部署脚本渲染四个 XML 和 workers 到 /work/runtime，复用共享配置，节点差异由启动命令和挂载决定。
3. **检查功能**。verify 以时间戳创建新的 HDFS 路径，比对原文，检查 `Live_repl=3`，向 YARN 提交 WordCount。仅在输出逐行匹配后打印 PASS。记录本次应用 ID，并与 RM 页面核对。每次运行 ID 不同。
4. **检查运维**。先读[风险与恢复说明](report/技术报告.md)，等作业结束后依次执行以下命令。禁止并行启动多次故障演练。

```powershell
./lab.ps1 checkpoint
./lab.ps1 drill
./lab.ps1 image
./lab.ps1 status
./lab.ps1 export
```

checkpoint 强制合并 edits。drill 只暂停第三台的 DataNode，确认 3→2→3，停机期间写入新块并验证副本补齐。image 在安全模式保存本地镜像并退出安全模式。export 将守护进程日志压缩到 .local，复测时另以 `./lab.ps1 verify 2>&1 | Tee-Object .local/verify.log` 等方式保存终端回显。实验数据保存在内存中，**关闭客户机即丢失**。导出所需文件后执行 `./lab.ps1 stop` 关闭本项目客户机。以后从 boot 重新开始。

## 排错与安全

- 使用 `./lab.ps1 shell` 进入专用客户机 /work。运行 `bash scripts/ctl.sh run hadoop01 'hostname; jps; hdfs dfsadmin -report'` 检查节点。每台节点日志位于 /data/logs，在控制机上对应 /nodes/节点名/data/logs。
- 初始化只允许在 NameNode 目录不存在时执行。已有 VERSION 会复用，目录异常则终止。不要使用强制格式化。重复 start 会查询守护进程状态。重跑 verify 采用新路径以保留旧结果。
- 若提示 find 不认识 -ls，确认 vm/packages.txt 包含 findutils，重新 prepare 并在新客户机中验证。若启动超时，查看 .local/boot.txt、端口占用和可用内存。下载链接失效时可将同版本、同哈希的文件放回 .local/apk 或 .local，再 prepare。若镜像站不可用，可从下方 Apache 归档取得 hadoop.tgz。
- 仅在隔离的实验网中使用。客户机没有外网路由，转发只绑定 127.0.0.1。SSH 密钥每台实验环境自行生成，不上传 .local、运行镜像、私钥或原始容器环境。实验使用简单认证，无 Kerberos，不用于生产环境。

## 依据与交付

参考 [Apache 集群配置文档](https://hadoop.apache.org/docs/r3.3.6/hadoop-project-dist/hadoop-common/ClusterSetup.html)、[HDFS 命令](https://hadoop.apache.org/docs/r3.3.6/hadoop-project-dist/hadoop-hdfs/HDFSCommands.html)、[MapReduce 教程](https://hadoop.apache.org/docs/r3.3.6/hadoop-mapreduce-client/hadoop-mapreduce-client-core/MapReduceTutorial.html)。WordCount 来自 Hadoop 官方示例 JAR。依赖来自 [Apache 发布归档](https://archive.apache.org/dist/hadoop/common/hadoop-3.3.6/)、[华为云镜像](https://mirrors.huaweicloud.com/apache/hadoop/common/hadoop-3.3.6/)、[Alpine](https://dl-cdn.alpinelinux.org/alpine/v3.21/) 与 [QEMU Windows 发行站](https://qemu.weilnetz.de/w64/)。课程截图列出的[教学视频](https://www.bilibili.com/video/BV1q5YkzUELS/)仅作课程资料索引。脚本和报告由 Codex 辅助编写，证据来自本机实验。日志截图通过 scripts/logview.cjs 选取原始行并保留行号，Web 截图来自实际服务。

本仓库只在本地保存。提交前请按课程要求独立复现、核对报告并补充个人说明。上传 Git 后核实教师能访问，私有仓库需按课程通知向 `nicezack` 授予只读权限。不要上传整个工作目录，使用 Git 跟踪文件。Git 备份可用 `git clone hadoop-lab.bundle hadoop-lab` 恢复。
