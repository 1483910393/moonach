# MoonACH 中文快速上手

**v0.3.0** · [在线演示](https://1483910393.github.io/moonach/) · [English](README.md) · [Mooncakes](https://mooncakes.io/docs/1483910393/moonach) · [持续集成](https://github.com/1483910393/moonach/actions/workflows/ci.yml)

MoonACH 用 MoonBit 解析、校验和生成每行 94 字节的 ACH 文件。它支持标准、IAT 和 ADV 布局，覆盖 23 个 SEC 代码与 13 种附加记录。可计算批次与文件控制总额、导入导出 JSON，并按 SEC 代码拆分或合并批次。校验器实现了部分 2024 年规则，校验成功不代表获得银行或行业认证。

## 在线体验

打开[浏览器演示](https://1483910393.github.io/moonach/)，选择「工资发放」。演示支持中英文，使用与 CLI 相同的 MoonBit 库，编译为 JavaScript 后在浏览器内处理文件。**请仅使用内置示例或脱敏样本。**本地导入支持最大 256 KiB 的 ASCII 格式 ACH 文件。

1. 选中第 3 行，点击「金额（分）」，查看高亮的第 30–39 列。
2. 点击「编辑原文」，把该行 `0000350000` 改成 `0000350001`，再点击「校验」。点击 `ACH027` 和 `ACH013`，可分别定位到尚未更新的批次总额和文件总额。
3. 点击「重算控制总额」，校验应通过，贷方合计变为 **$5,250.51**。在「记录」或「JSON」页点击「下载」，可保存对应格式的文件。
4. 切换到「错误样本」并重算。路由号校验位仍有误，因此会保留 `ACH032`。

另外三个样本展示退回、跨境汇款和会计通知。构建脚本从 MoonBit 字段声明生成 23 种记录布局，检查每种布局能否连续覆盖 94 字节。

## 从源码运行

安装 MoonBit，确认 `moonc` 至少为 `1.0.0-rc3`。以下命令适用于 Bash 和 PowerShell 7。

```bash
git clone https://github.com/1483910393/moonach.git
cd moonach
moon version --all
moon update
moon run cmd/main -- validate examples/payroll_ppd.ach
```

工资示例应显示 `"valid": true`，共 1 批、2 笔明细、1 条附加记录，贷方合计 525050 分。使用 `inspect` 导出完整 JSON，再用 `from-json` 恢复 ACH 文本并重新校验。

```bash
moon run cmd/main -- inspect examples/payroll_ppd.ach > _build/payroll.json
moon run cmd/main -- from-json _build/payroll.json > _build/roundtrip.ach
moon run cmd/main -- validate _build/roundtrip.ach
```

负例可以用 `moon run cmd/main -- validate examples/bad_hash.ach`。程序会返回退出码 1 并报告错误。使用 `format` 可以重算控制总额和填充记录，原始路由号有误时仍会报告 `ACH032`。

## 本地运行浏览器演示

确保能在命令行调用 `moon`、Node.js 和 Python 3。在克隆后的项目根目录执行以下命令，打开 [127.0.0.1:8080](http://127.0.0.1:8080/)。

```bash
node tools/build_web.mjs
python -m http.server 8080 --bind 127.0.0.1 --directory _build/playground
```

如果本机使用 `python3` 命令，请将 `python` 替换为 `python3`。构建完成后，如需复测浏览器交互，可在 Python 虚拟环境中安装 `playwright==1.66.1`，再运行 `python -m playwright install chromium` 和 `python tests/playground_test.py -v`。测试会自行启动本地服务器。

## 作为库使用

在自己的 MoonBit 模块中依次运行 `moon update` 和 `moon add 1483910393/moonach`，在调用方的 `moon.pkg` 中加入以下导入。

```text
import {
  "1483910393/moonach",
}
```

可执行的 [MoonBit 示例](README.mbt.md) 展示了如何用构建器生成文件、校验、序列化、合并与拆分。只在黑盒测试中使用时，在导入块末尾加上 `for "test"`。

## 输入规则（自 0.2.1 起）

- 标准和 IAT 单笔金额最多 10 位，ADV 最多 12 位。金额使用非负整数分。20 位 ADV 控制字段中的值仍须能由 `Int64` 精确表示。
- JSON 接受无符号整数或十进制数字字符串。不要传入小数、指数、负数和重复键。省略整个控制对象时会自动重算，显式提供控制对象时应同时给出借、贷总额。
- 建议先调用 `validate` 检查业务规则，再调用 `serialize_checked` 检查金额范围、路由号的位数和数字格式以及输出记录。旧版 `serialize` 保留原接口，适合已校验的数据。
- 日期校验按 2000 至 2099 年解释两位年份。批次合并保留描述日期、结算日期及 IAT 外汇信息不同的批头。可用流水号耗尽时保留原有批次。

## 复现检查

校验器按文件、批次、交易、SEC、附加记录和 IAT 拆分规则。新增测试覆盖错误位置、金额边界、异常 JSON、重复流水号和 IAT 记录顺序。持续集成在 Linux、macOS 和 Windows 运行调试和发布模式测试，同时运行浏览器交互测试，并要求 MoonBit 覆盖率至少达到 90%。

```bash
moon check --target all --deny-warn
moon fmt --check
moon build --target wasm-gc --deny-warn
moon test --target wasm-gc --deny-warn
moon run cmd/main -- corpus-check tests/corpus/valid tests/corpus/invalid
moon coverage analyze -- -f full_summary
```

预期 65 份有效样本全部通过，45 份无效样本全部拒绝。运行 `python tests/cli_test.py -v` 可单独复测 CLI。具备原生编译工具链时，可将构建和测试目标换成 `all`，再执行 `moon test --target all --release --deny-warn`。Windows 原生构建需要兼容 MSVC 的工具链和 Windows SDK。

本项目采用 [Apache-2.0](LICENSE)。[Go 对照工具](tools/oracle/verify_ach.go) 仅供独立测试使用。
