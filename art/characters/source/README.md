# 回收员模型

Reclaimer.blend 是完整静态装配，单位为米。身体网格的原点对齐骨骼关节，Blender 中面朝 +Y，Godot 中面朝 -Z。标记 from_godot 的物件由游戏装配回传，包含静止的软管。动画、骨架、软管变形和可换装备以 Godot 场景为准。

在项目根目录执行以下命令可从参数重新生成。build.py 会覆盖手工修改过的同名文件，请先另存手工版本。

~~~sh
python art/characters/build_bio_atlas.py
blender --background --factory-startup --python-exit-code 1 --python art/characters/source/build.py
godot --headless --import
godot --headless --script res://art/characters/build_bio_worker.gd
godot --headless --script res://tests/bio_worker_test.gd
godot --headless --script res://art/characters/export_fittings.gd
blender --background art/characters/source/Reclaimer.blend --python-exit-code 1 --python art/characters/source/assemble.py
~~~

手工改模时，仅导出未标记 from_godot 的身体网格到上一级的 reclaimer.glb，保留物件名称、关节原点、UV 与法线，关闭材质导出。随后从 Godot 导入步骤开始。装备位置、斜背带贴合和实际材质在 build_bio_worker.gd 中调整。更改鞋底尺寸时同步校准 bio_worker.gd 中的落脚计算。
