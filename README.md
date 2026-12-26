# Dbear-Cubtato · 小熊薯

Cubtato = (bear) cub + potato。目标版本：Brotato 1.2.0.7、ModLoader 6.2.3、Godot 3.x。
独立模组，不依赖卡皮巴拉或其他内容加载器。基础套组 `dbear_cubtato` 包含熊熊（Teddy / Мишка）和小魔女（Witchling / Ведьмочка）。

## 新增内容

| 分组 | 存放位置 | 内容清单 | 套组资源（位于 content_data/item_sets/） |
| --- | --- | --- | --- |
| 本体，无 DLC 也能用 | `content/base/` | `content_data_base.tres` | `item_set_base.tres` |
| 深海 DLC（abyssal_terrors） | `content/dlc_1/` | `content_data_dlc_1.tres` | `item_set_dlc_1.tres` |
| 丛林 DLC（primal_dread） | `content/dlc_2/` | `content_data_dlc_2.tres` | `item_set_dlc_2.tres` |

1. 在对应分组的 `characters/`、`items/`、`weapons/`、`stats/` 或 `challenges/` 下为每个内容建独立文件夹。专属脚本、场景、图标和效果资源放在一起；跨内容复用的资源放 `shared/`。
2. 打开 `content_data/` 里的清单，展开 `item_set`，把数据资源拖入对应数组。例如普通道具放入 `item_set_base.tres → items`。每个武器品质单独登记，使用不同的 `my_id`。建议 ID 加 `cubtato_` 标识，例如 `item_cubtato_honey`。
3. 武器词条（`sets`，不是物品套组）、升级、消耗品、实体、效果、区域、头目、效果行为与翻译直接填入对应清单，不重复填入套组。注册效果资源不会自动实现自定义行为。
4. 套组图标、横幅和配色在 `content_data/item_sets/update_data.tres`，目前用原版土豆图标占位。新增翻译同时更新 `translations/zh.tres`、`en.tres` 和 `ru.tres`，每对字符串分别是键与译文。
5. 重启游戏验证注册。三个分组只是开发时的分类，游戏内共用一个开关。DLC 按启动时的所有权加载；依赖可禁用属性的物品还需按原版填写 `required_dlc_stat`。不要在基础资源中直接引用 DLC 内容。

### 给已有角色添加初始武器

在对应的 `content_data_*.tres → starting_weapons` 增加一行。第 0 格拖入武器的 `*_data.tres`，后面每格拖入一个角色的 `*_data.tres`。一行对应一把武器，可配置多行。比如：

```text
[瓶装蜂蜜 I, 全能者, 猎人]
[另一把武器, 猎人]
```

加载时只追加到指定角色的 `starting_weapons`，不改 `starting_items` 或角色源文件。相同武器品质按 `my_id` 去重，解锁和套组限制由原版选择界面处理。涉及 DLC 的行放在相应 DLC 清单中。

## 新增脚本扩展

在 `extensions/` 按职责建脚本，第一行写原版脚本路径，例如 `extends "res://singletons/run_data.gd"`。
把保存好的 `.gd` 文件拖入 `loader/content_loader.tres → extension_scripts` 的资源数组，例如 `extensions/run/run_data.gd`。不用填写路径或在入口脚本手动注册。启动时只读出这些资源的外部引用路径，不预载扩展；这个配置只用来放扩展引用。

- `run/progress_data.gd`：保留原版 DLC 检查，随后在挑战与存档加载前登记内容。**不要移除这个入口。**
- `run/run_data.gd`：在创建玩家、重置或续档时补齐效果槽位和计数。`services/item_service.gd`：物品池处理。`services/weapon_service.gd`：通用武器出手、命中和派生投射物接口。`ui/text.gd`：为小熊薯效果的指定翻译参数上渐变色。
- 扩展在 DLC 检查前安装。不要提前加载 DLC 专属脚本或资源。覆写时保持原签名和父方法调用；新增成员用 `cubtato_` 前缀，避免与其他模组同名。无需注册全局类。

## 加载顺序

`mod_main.gd` 只启动加载器。 `loader/content_loader.gd` 先向 ModLoader 登记脚本路径，再根据原版返回的 DLC ID 读取清单。 `loader/content_data.gd` 定义检查器字段；`loader/content_registry.gd` 合并运行时副本、去重并刷新物品缓存。不会强制开启玩家已禁用的套组。

## 新增效果和渐变配色

战斗场景可调用 `cubtato_spawn_item_consumable(item_id_hash)` 掉落果实，也可用第二个参数传入落点 `Vector2`。有存活玩家能获得该道具时，果实显示道具图标；拾取保留原版回血，并再次按拾取者的道具上限判断是否发放。

角色的 `*_data.tres` 放在角色目录根部；外观资源和图片放 `appearances/`。每个角色效果单独建立 `effects/<角色英文文件名>_effect_<编号>.tres`，编号从 0 开始，例如 `effects/teddy_effect_0.tres`，再将资源填进角色的 `effects` 数组。不需要创建占位效果。

共用效果 `shared/effects/leg_tint/leg_tint.tres` 已注册。用作角色效果时可将它另存到角色的 `effects/` 并按规则命名；只需设置 `gradient`。渐变沿腿部图片从上到下应用，保留黑色、HSV 明度和透明度，给白色高光上色；渐变色的透明度只控制染色强度。角色预览和战斗共用配色。

普通效果资源可直接挂 `shared/effects/cubtato_base_effect.gd`。需要额外行为时，新脚本继承该路径，并为新脚本定义唯一的 `get_id()`。

要注册新键，把效果 **`.tres` 资源**拖进所属 `content_data_*.tres → effects`。加载器会自动登记其脚本和键，只填脚本也可以，但只登记反序列化类型。相同类型的键只登记一次，不覆盖原版或其他模组的槽位。

| `registration_type` | 初始化 | 用法 |
| --- | --- | --- |
| `NONE` | 不新增键 | 复用已有键，或效果无需写入玩家数据 |
| `AS_VALUE` | `key: 0` | 原版数值效果，可用 `RunData.get_player_effect(Keys.generate_hash(key), player_index)` 取值 |
| `AS_ARRAY` | `custom_key: []` | 存基础数据，继续使用原版数组 `storage_method`（如 `APPEND_KEY_VALUE`）。如果自定义 `apply()` 且没有 `custom_key`，可以用 `key` |
| `FULL_SERIALIZED` | `custom_key: []`（未填则用 `key`） | 默认把 Effect 实例存进数组，并登记原版全量存档规则。子类新增的资源字段应在 `serialize()` / `deserialize_and_merge()` 中编码为 JSON 可保存的数据并恢复 |

`arg_gradients` 按占位符编号设置，每项是 `[Gradient, bool]`。例如 `[[gradient, true], []]` 只改变 `{0}`；`[gradient, false]` 和空项都走原版配色。翻译中可以自由调换或重复参数，渐变仍按编号对应。子类尽量覆盖 `get_args()` 提供参数，这样能继续使用父类的翻译、符号格式和渐变。

### 武器攻击效果

- 继承共有 Effect，创建 `.tres` 并用 `FULL_SERIALIZED` 注册。实现 `cubtato_on_weapon_shot(weapon, attack_id)`，加载器就会自动连接出手流程，不必修改武器服务。
- 只在出手触发时返回空字典；需要后续命中时返回状态字典，实现 `cubtato_on_weapon_contact(target, hitbox, context, state)`。同一次攻击的弹丸和派生爆炸共享 `state`；可选的 `fixed_damage` 会让该次攻击以固定伤害结算。多个效果同时要求固定伤害时取较低值。
- 场景、武器属性和爆炸配置用导出资源，直接在 `.tres` 中拖入。续档可用 `cubtato_get_effect_template()` 找回已注册资源上的配置引用，不用按路径加载。需要原版追踪计数时，实现 `cubtato_get_tracking_defaults()`，返回「追踪键 → 初始值」字典。
- 本模组自有投射物可继承 `shared/projectiles/owned_player_projectile.gd`，通过 `cubtato_spawn_owned_projectile()` 发射时必须提供真实的 `from_player_index`。爆炸使用 `cubtato_explode_owned()`，命中箱、吸血和派生弹沿用发射者编号，对象回收时清空本次归属。
