extends Resource

# 角色、道具、武器、属性和挑战统一在原版 ItemSetData 里编辑。
export(Resource) var item_set

# 每行：[武器资源, 角色资源, 角色资源, ...]。只增加初始武器选项。
export(Array, Array, Resource) var starting_weapons: Array = []

# 不属于 ItemSetData 的资源按原版服务分类。
export(Array, Resource) var sets: Array = []
export(Array, Resource) var upgrades: Array = []
export(Array, Resource) var consumables: Array = []
export(Array, Resource) var entities: Array = []
# 拖入 Effect .tres 自动登记脚本和存储槽位；只拖入脚本时仅登记反序列化类型。
export(Array, Resource) var effects: Array = []

export(Array, Resource) var zones: Array = []
export(Array, Resource) var bosses: Array = []

export(Array, Resource) var scene_effect_behaviors: Array = []
export(Array, Resource) var player_effect_behaviors: Array = []
export(Array, Resource) var enemy_effect_behaviors: Array = []

export(Array, Translation) var translations: Array = []
