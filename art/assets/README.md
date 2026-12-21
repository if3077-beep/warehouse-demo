# 工业场景资源库

本资源库用于 Godot 4.8、GL Compatibility 的地下仓储区 Demo。以 B3 横向通廊和相邻 A6 高架仓北作为样板，统一原有混凝土、磨损油漆和低模工业道具的视觉风格。

## 素材来源与版本

| 来源 | 导入版本 | 已纳入资源库 | 授权 |
| --- | --- | --- | --- |
| [PSX Industrial Props Vol. 1](https://bigfatcaracal.itch.io/psx-industrial-props-vol-1) | 1.0.0，作者 Big Fat Caracal，`psx-industrial-props-v1.0.0-cc0.zip` | 完整 32 个模型、8 张原始 128×128 纹理 | CC0 1.0 |
| [Modular Sci-Fi MegaKit](https://quaternius.com/packs/modularscifimegakit) | Quaternius 免费 Standard 版，2025-04-22 的 [itch.io 下载页](https://quaternius.itch.io/modular-sci-fi-megakit) | 从实际免费包选择 28 个模型和 16 张所需共享纹理 | CC0 1.0 |

两个 ZIP 均已实际下载和检查。原始文件的 SHA-256、模型 ID、分类和相对路径记录在 `catalog.json`，许可证原文和 PSX 原始说明在 `licenses/`。资源库只保留本项目所需的模型格式、共享纹理及许可文件，方便团队共同修改。

PSX 的原始 GLB 转为外部纹理的 glTF 2.0 + BIN，模型几何、UV 与真实尺寸来自原始包。32 个模型共同引用 8 张纹理，避免 Godot 从每个 GLB 再提取一份相同图片。Quaternius 的 glTF 和 BIN 保留原模型几何，并重定向到 16 张共享的 512 像素级纹理。对钢铁提亮、铁锈和红色用品降饱和，保留原始复古像素纹理信息。运行时关闭科幻材质的额外发光、降低金属反射、统一粗糙度；原有 `warehouse_palette.gd` 持续管理建筑材料、地面污渍、灯具与标识。

如需从原始压缩包重新导入，使用以下脚本（依赖 Python 和 Pillow）。

```powershell
python art/assets/import_cc0.py <psx-zip> <quaternius-standard-zip>
.\.tools\godot\4.8-stable\Godot_v4.8-stable_win64_console.exe --headless --path . --import
```

## 分类及调用方式

- `environment/{walls,floors,ceilings,doors,pipes,structures}/`：建筑外观与构件。
- `props/{storage,industrial,electronics,furniture,decoration}/`：静态装饰、储物、工业设备与家具模型。
- `items/{tools,supplies}/`：工具和消耗品的模型。任务货箱采用 `props/storage/psx_military_ammo_box.gltf` 的共享模型，按任务用途设置颜色、碰撞与标签。
- `textures/{psx,quaternius}/`：共享纹理。基础建筑材料继续位于 `art/warehouse/`，统一配置在 `warehouse_palette.gd` 和 `industrial_library.gd`。
- `prefabs/industrial_prefabs.gd`：程序化组合模板及房间类型权重。
- `catalog.gd`：运行时目录，由导入脚本生成。模型 ID 使用 `psx_` 和 `q_` 前缀及小写名称。

已有房间网格为 8×8 米，玩家身高 1.68 米、碰撞半径 0.29 米，天花板高 4.2 米，标准通道宽约 2.72 米。模型自动按导入后的边界盒归一到地面中心，保留源模型的尺寸或接受按米指定的目标尺寸。资源库提供 0.25 米吸附与可旋转基底。建筑碰撞由已有地图墙体、分隔墙及滑门控制，导入模型用于外观和结构附件。

```gdscript
# 由 WarehouseArt.begin_room() 与 finish_room() 包围调用。
_art.place_model("psx_fuse_box", world_position, Vector3(0.62, 0.8, 0.24), wall_basis, true)
_art.place_group("storage", clear_floor_position)
```

普通墙体、通风墙、管线墙、配电墙、观察面板、原有工业滑门和加固门框都基于现有墙体分段组合。观察窗采用带深色背板的检修观察面板，墙体仍为实体。走廊转角、T 型与十字通道沿 `warehouse_layout.gd` 的实际邻接边生成天花板管道和地面组件。多个房间可以直接复用相同模型或模板，无须修改源 GLTF 文件。

## 自动布置和交互

组合库包含仓储货架、托盘货运、维修工作台、工业设备、废弃角落、监控工作台、应急设施、办公台及紧凑服务柜组，共 9 类、18 种摆放变体。尺寸、旋转及小件选择随房间种子确定，房间代码对应独立的功能类型及加权道具池。

房间设置时对组合占地包围矩形检查可行走轮廓、已预留占地、中央通行路线和宽门口，斜切房间使用未切除的角落。货架上的物品依据原模型实际层板高度放置。大件使用简化碰撞；顶部管线、贴花、细小道具等保持静态装饰。

| 运行时类别 | 当前接入情况 |
| --- | --- |
| 静态装饰 | 合并到房间材质批次，按需设置简化碰撞 |
| 可推动 | 油桶采用独立圆柱碰撞和质量、阻尼，支持角色碰撞推动 |
| 可拾取 | 两个任务货箱使用导入模型，复用拾取、携带、放下、交付流程 |
| 可搜索 | 货架、货箱、柜子可按 E 检查并记录已检查状态，当前显示搜索反馈 |
| 功能设备 | 监控台保留六路监控，配电箱和门禁支持状态检查 |

资源目录的 `kind` 描述模型未来可承担的用途，运行时静态装饰与实际交互物品的行为由房间放置及任务逻辑决定。例如摆在货架上的医疗箱当前属于装饰，后续可以复用其模型实现可拾取消耗品。Demo 当前为单机，尚无网络复制层，后续多人联机需同步物理体、容器查询状态及任务物品。

## 性能策略

- 每个房间独立合并静态材质批次，保持房间级视锥剔除；同模型达到 8 次的房间使用 `MultiMeshInstance3D`。
- 模型、归一化网格及工业材质按 ID 或纹理路径缓存。移动物品保留独立实例。
- 共享纹理启用 Mipmaps，PSX 纹理保持 128×128，Quaternius 纹理限制为最长边 512 像素。采用最近邻采样并结合 Mipmaps。
- 实体墙和隔墙生成单房间遮挡体。开启 Godot 遮挡剔除，滑门开口本身保持可见。手电筒仍采用上轮的单聚光灯、阴影贴图及近距离曝光调整；B3 多出的电池应急灯无实时阴影。
- 模型导入使用 Godot 原生 LOD 生成配置。房间批次不额外生成自定义 LOD，后续按更大地图和实际性能采样决定。

## 实施与验证记录（2026-12-21）

| 阶段 | 完成内容 | 实际测试 |
| --- | --- | --- |
| 1. 资源导入 | 两个原始 CC0 ZIP、60 个模型、24 张共享纹理、许可、目录及归一化缓存 | Godot 无窗口导入成功，`INDUSTRIAL_ASSET_OK: 60 normalized models` |
| 2. 样板房 | 种子 17，B3 通廊和 A6 仓储区，强化配电箱、货架、储物设备、门禁、管道、地面排水格栅与应急灯 | RTX 3050 的 Compatibility 实际渲染，开启及关闭设施灯、手电筒、各方向相机截图检查 |
| 3. 模块及组合 | 9 类组合、18 种变体，墙面、门框、走廊服务构件、复用碰撞和材质缓存 | `INDUSTRIAL_PREFABS_OK: 18 variants, 5 pushable props` |
| 4. 随机地图 | 接入不同功能房、斜切房、走廊与出入口，保留原有连通规则及目标点 | 400 个地图种子，383 种楼层轮廓、53 种任务房间组合；种子 17、97、294 共检查 95 条实际门洞通路 |
| 5. 功能及性能 | 搜索、推动、任务箱拾取携带放下交付、六路监控及手电筒，静态批次/实例化/遮挡剔除 | `WAREHOUSE_GENERATION_OK`，三种实际场景通过物理通行及完整任务回归；单机实际 GPU 画面与推动验证 |

最终随机场景统计：种子 17 生成 289 个导入模型摆放，562 个材质批次；种子 97 生成 260 个摆放、513 个材质批次及 2 个 MultiMesh 批次；种子 294 生成 308 个摆放、538 个材质批次及 2 个 MultiMesh 批次。种子 17 的实际角色移动推动测试中，油桶水平位移 0.67 米。

### 实时渲染采样

测试设备 NVIDIA GeForce RTX 3050 Laptop GPU，Godot 4.8 Compatibility，1440×810，固定种子 17，同一机位每组采样 40 个渲染帧。以下数据为本机短时采样，具体帧率与机器和运行条件相关。

| 画面 | 开启遮挡剔除 draw calls | 关闭遮挡剔除 draw calls | 开启时平均帧时间 |
| --- | ---: | ---: | ---: |
| B3 手电筒直照通道 | 108 | 423 | 15.05 ms（66.4 FPS） |
| A6 手电筒照射样板间 | 345 | 718 | 14.98 ms（66.7 FPS） |
| A6 设施灯开启 | 255 | 未采样 | 15.18 ms（65.9 FPS） |

最终画面确认 B3 纵向门框和远处电池应急灯、A6 左侧检修配电箱、双货架、右侧储物柜及油桶可辨识，主要通行区域可通过。原始运行记录见 `validation/seed17-render.txt`。

测试命令：

```powershell
.\.tools\godot\4.8-stable\Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/industrial_asset_test.gd
.\.tools\godot\4.8-stable\Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/warehouse_generation_test.gd
```

关键修改文件：`art/assets/import_cc0.py`、`catalog.json`、`catalog.gd`、`industrial_library.gd`、`prefabs/industrial_prefabs.gd`、`warehouse.gd`、`warehouse_art.gd`、`main.gd`、`player.gd`、`tests/industrial_asset_test.gd`、`tests/warehouse_generation_test.gd`。导入的模型和纹理、Godot `.import` 元数据及原始许可证文件同样属于本次交付。
