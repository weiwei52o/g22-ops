p = r'D:\G22_PROJECT_MEMORY\05_失败尝试与纠正记录.md'
b = open(p,'rb').read()
print('前3字节', b[:3])
entry = '''
### FAIL-20261129-013 ｜ CTimeEventSender / UserNotify 路数证伪

- 时间：2026-11-29 03:45
- 目标：D:\\g22\\_newshop\\server\\GameServer64_ch1\\ChinaPTC\\server\\UserNotify(x64).dll（231,424 B）
- 方法：pefile 取段表 + capstone 全量反汇编 .text（35,709 条指令）；由 IAT(0x18002A020/0x18002A028/0x18002A030) 回溯调用点
- 结果：全 DLL 只有 1 个函数读 INI（0x180003650 CTimeEventSender::readConfig），键固定为 [UserNotify] 段 4 项：TimeServerIP(默认"") / TimeServerPort(默认 10) / ServiceCode(默认"") / LoginServerID(默认 10)；尾部 'cmp [rdi+0x50],0' 即端口为 0 才返回失败
- 结论：该模块只做"登录/登出事件上报给外部时间服务器"，全文 GainExp/plw_/ActionEffect 均 0 命中，无经验调用链、无 5000 常量 → 与"在线挂机 +5000 exp"无关
- 日志解释：config.ini 不存在 → TimeServerIP 空 → socket 无目标 → 每次登录重试 6 次后 Return:-1（现象正常，非故障）
- 状态：已排除，未改动任何文件
'''
with open(p, 'a', encoding='utf-8') as f:
    f.write(entry)
print('05 追加完成，行数', sum(1 for _ in open(p, encoding='utf-8')))
