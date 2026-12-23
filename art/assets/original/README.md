# B3 工业设备 01

十件原创静态道具，按米建模。参考实物结构，没有复制参考照片。Blender 使用 Z 向上、正面朝 -Y。Godot 中正面朝 +Z，工业资源库把原点归到包围盒底面中心。

| 区域 | 资源 ID | 三角面 |
|---|---|---:|
| A6 | b3_compressor | 1558 |
| A6 | b3_pallet_jack | 922 |
| A6 | b3_roll_cage | 1462 |
| A6 | b3_floodlight | 1040 |
| 仓库货架 | b3_sample_case | 408 |
| B3 | b3_eyewash | 738 |
| 设备间 | b3_diesel | 1310 |
| 配电间 | b3_switchgear | 1774 |
| N1 | b3_wash_booth | 702 |
| 仓库或实验室 | b3_overpack | 578 |

## 编辑与导出

打开 source/B3_Industrial.blend，每件设备是独立网格，可在编辑模式用 L 选择相连零件。导出单件时只选该对象，将位置归零，使用 GLB 并保留 UV。图集已打包。Godot 加载时用 industrial_library.gd 绑定共享的 enamel.png，保持最近邻采样和 mipmaps。

从项目根目录执行以下命令可重新生成全部文件。重建会覆盖 blend 和 GLB，先另存手工修改。图集使用 Pillow，生成标识时使用 Windows 字体。

    python art/assets/original/source/atlas.py
    blender --background --factory-startup --python-exit-code 1 --python art/assets/original/source/build.py
    godot --headless --import
    godot --headless --script res://tests/warehouse_generation_test.gd
    godot --script res://tests/industrial_capture.gd -- <输出目录>

种子 17 展示全部十件。其他种子按房型和通道预留选择性放置。仓储区密封桶复用可推动物体，工作灯、冲洗舱与机器目前作为布景，未增加独立操作逻辑。
