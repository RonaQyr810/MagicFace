# 面相适配度匹配规则（代码化）

## 三大匹配逻辑

### 逻辑一：互补增强（权重 0.3）

寻找四维标签中**相反或差异最大**的维度：

- 脸型：A↔B、A↔C、B↔C 互补得分高；相同得分低
- 眉眼：strongBrow_softEye ↔ softBrow_sharpEye 最高分
- 唇颏：lipStrong ↔ chinStrong 最高分

```
complementScore = mean([
  faceShapeComplement(A, B),
  browEyeComplement(A, B),
  lipChinComplement(A, B)
]) * 100
```

### 逻辑二：相似共振（权重 0.2）

计算双方比例特征向量的余弦相似度：

- 内眼角间距/脸宽
- 眉眼间距/脸长
- 天庭 / 人庭 / 地格比例向量
- 面相格局比例向量

```
resonanceScore = cosineSimilarity(metricsA, metricsB) * 100
```

### 逻辑三：价值观锚点（权重 0.5）

同维度相同标签得分高（价值观一致）：

| 维度 | 同标签加分 |
|------|-----------|
| noseEar | 双方 noseStrong 或双方 earStrong |
| lipChin | 双方 lipStrong 或双方 chinStrong |
| faceShape | 双方同等级 |

```
anchorScore = anchorMatchRate * 100
```

## 组合类型判定

| archetype | 触发条件 |
|-----------|----------|
| powerDuel | 双方 B 力量型 + 下颌角明显 |
| yinYang | 一方 A 圆润 + 一方 B/C 力量/智慧 |
| kiteLine | 一方眼尾上扬 + 一方下巴敦厚(下颌圆润) |
| twinFlame | resonanceScore > 80 且 faceShape 相同 |

## 报告模版

模版 JSON 位于 `data/archetype-templates/`，由 `ReportTemplateEngine` 填充。
