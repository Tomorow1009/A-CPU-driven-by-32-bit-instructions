#!/usr/bin/env python3
"""
单独的串口发送和接收脚本 (uart.py)
功能：
1. 允许用户直接在终端粘贴多行机器码（例如 bin.txt 里的 8 位二进制内容）。
2. 自动逐条通过串口发送。
3. 如果检测到发送了 '11110000' (只读指令)，自动从串口读回 1 个字节数据并打印。
"""

import argparse
import sys

# 尝试导入串口库
try:
    import serial
except ImportError:
    print("请先安装 pyserial 库，运行：uv pip install pyserial 或 pip install pyserial")
    sys.exit(1)

def main():
    # 1. 设置命令行参数（端口和波特率）
    parser = argparse.ArgumentParser(description="通过终端粘贴机器码并串口发送")
    parser.add_argument("--port", required=True, help="串口号，例如 COM3")
    parser.add_argument("--baud", type=int, default=115200, help="波特率，默认 115200")
    args = parser.parse_args()

    # 2. 打开串口
    print(f"正在打开串口 {args.port} (波特率 {args.baud})...")
    try:
        ser = serial.Serial(port=args.port, baudrate=args.baud, timeout=1)
    except Exception as e:
        print(f"打开串口失败: {e}")
        return
    print("串口打开成功！\n")

    # 3. 提示用户输入/粘贴数据
    print("请在下方粘贴机器码（每行一条 8 位的二进制，如 01001010）：")
    print("粘贴完成后：")
    print(" - Windows 请按 Ctrl+Z 然后回车")
    print(" - Linux/Mac 请按 Ctrl+D")
    print("-" * 50)

    # 读取终端里的所有输入（支持大段复制粘贴代码）
    input_data = sys.stdin.read()

    # 4. 把大块文本按行切分，去掉两边空格和空行
    lines = [line.strip() for line in input_data.split('\n') if line.strip()]

    if not lines:
        print("未检测到输入数据，程序退出。")
        ser.close()
        return

    print(f"\n解析到 {len(lines)} 条指令，开始逐条发送...")

    # 5. 循环发送每一条机器码
    for i, line in enumerate(lines):
        # 简单校验：必须是 8 个字符，且只包含 0 和 1
        if len(line) != 8 or not all(c in '01' for c in line):
            print(f"警告: 第 {i+1} 行 '{line}' 不是规范的 8 位二进制，跳过！")
            continue

        # 把二进制字符串转成字节数字 (0~255)
        byte_val = int(line, 2)

        # 通过串口发送这 1 个字节
        ser.write(bytes([byte_val]))

        # 6. 特殊指令判断：如果是 11110000，则读回一次数据
        if line == "11110000":
            print(f"--> [发送成功] {line} (触发读回数据...)")
            
            # 等待读取 1 个字节
            read_data = ser.read(1)
            if read_data:
                
                print(f"    [接收数据] Dout: {read_data[0]:08d}")
            else:
                print("    [接收超时] 未读到数据。")
        else:
            # 普通发送仅提供一个小提示，防止刷屏（不需要可删掉下面这行）
            print(f"--> [发送成功] {line}")

    # 收尾关闭串口
    print("-" * 50)
    print("所有发送动作完成！")
    ser.close()

if __name__ == "__main__":
    main()
