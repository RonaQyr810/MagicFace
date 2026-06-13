import CoreLocation
import Foundation

/// 国家 → 省/州 → 市 → 区 四级行政区划数据。
struct MagicFaceRegionCountry: Identifiable, Equatable {
  let id: String
  let name: String
  let defaultTimezone: String
  let provinces: [MagicFaceRegionProvince]

  init(name: String, defaultTimezone: String, provinces: [MagicFaceRegionProvince]) {
    self.id = name
    self.name = name
    self.defaultTimezone = defaultTimezone
    self.provinces = provinces
  }
}

struct MagicFaceRegionProvince: Identifiable, Equatable {
  let id: String
  let name: String
  let cities: [MagicFaceRegionCity]

  init(name: String, cities: [MagicFaceRegionCity]) {
    self.id = name
    self.name = name
    self.cities = cities
  }
}

struct MagicFaceRegionCity: Identifiable, Equatable {
  let id: String
  let name: String
  let districts: [String]

  init(name: String, districts: [String]) {
    self.id = name
    self.name = name
    self.districts = districts.isEmpty ? ["—"] : districts
  }
}

/// 用户选中的四级地址。
struct MagicFaceRegionSelection: Equatable {
  var country: String
  var province: String
  var city: String
  var district: String

  var displayText: String {
    [country, province, city, district]
      .filter { !$0.isEmpty && $0 != "—" }
      .joined(separator: " · ")
  }

  var storageText: String {
    displayText
  }

  static let `default` = MagicFaceRegionCatalog.defaultSelection

  static func from(stored text: String) -> MagicFaceRegionSelection {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return .default }

    let parts: [String]
    if trimmed.contains(" · ") {
      parts = trimmed.components(separatedBy: " · ")
    } else if trimmed.contains(" / ") {
      parts = trimmed.components(separatedBy: " / ")
    } else {
      return MagicFaceRegionCatalog.matchLegacyCity(trimmed) ?? .default
    }

    guard let country = MagicFaceRegionCatalog.countries.first(where: { $0.name == parts[0] }) else {
      return MagicFaceRegionCatalog.matchLegacyCity(trimmed) ?? .default
    }

    let provinceName = parts.count > 1 ? parts[1] : country.provinces.first?.name ?? ""
    guard let province = country.provinces.first(where: { $0.name == provinceName })
      ?? country.provinces.first else {
      return .default
    }

    let cityName = parts.count > 2 ? parts[2] : province.cities.first?.name ?? ""
    guard let city = province.cities.first(where: { $0.name == cityName })
      ?? province.cities.first else {
      return MagicFaceRegionSelection(
        country: country.name, province: province.name,
        city: province.cities.first?.name ?? "", district: province.cities.first?.districts.first ?? "—"
      )
    }

    let districtName = parts.count > 3 ? parts[3] : city.districts.first ?? "—"
    let district = city.districts.contains(districtName) ? districtName : (city.districts.first ?? "—")

    return MagicFaceRegionSelection(
      country: country.name,
      province: province.name,
      city: city.name,
      district: district
    )
  }
}

enum MagicFaceRegionCatalog {
  static let countries: [MagicFaceRegionCountry] = [
    china,
    japan,
    unitedStates,
    unitedKingdom,
    other,
  ]

  static var defaultSelection: MagicFaceRegionSelection {
    let country = china
    let province = country.provinces[0]
    let city = province.cities[0]
    return MagicFaceRegionSelection(
      country: country.name,
      province: province.name,
      city: city.name,
      district: city.districts[0]
    )
  }

  static func country(named name: String) -> MagicFaceRegionCountry? {
    countries.first { $0.name == name }
  }

  static func suggestedTimezone(for selection: MagicFaceRegionSelection) -> String {
    country(named: selection.country)?.defaultTimezone ?? "UTC+8 北京时间"
  }

  /// 将 CoreLocation 反查结果映射到四级地址（优先匹配内置行政区划）。
  static func region(from placemark: CLPlacemark) -> MagicFaceRegionSelection {
    let countryName = normalizedCountryName(
      placemark.country,
      isoCode: placemark.isoCountryCode
    )
    let provinceRaw = placemark.administrativeArea ?? ""
    let cityRaw = placemark.locality
      ?? placemark.subAdministrativeArea
      ?? provinceRaw
    let districtRaw = placemark.subLocality
      ?? placemark.thoroughfare
      ?? "—"

    if let country = resolveCountry(countryName: countryName, placemark: placemark),
       let matched = matchSelection(
         in: country,
         provinceRaw: provinceRaw,
         cityRaw: cityRaw,
         districtRaw: districtRaw
       ) {
      return matched
    }

    return MagicFaceRegionSelection(
      country: countryName,
      province: normalizedAdminName(provinceRaw, fallback: provinceRaw),
      city: normalizedCityName(cityRaw, fallback: cityRaw),
      district: districtRaw.isEmpty ? "—" : districtRaw
    )
  }

  private static func resolveCountry(
    countryName: String,
    placemark: CLPlacemark
  ) -> MagicFaceRegionCountry? {
    countries.first { $0.name == countryName }
      ?? countries.first { fuzzyEqual($0.name, placemark.country ?? "") }
  }

  private static func matchSelection(
    in country: MagicFaceRegionCountry,
    provinceRaw: String,
    cityRaw: String,
    districtRaw: String
  ) -> MagicFaceRegionSelection? {
    guard let province = country.provinces.first(where: {
      fuzzyEqual($0.name, provinceRaw) || fuzzyEqual($0.name, cityRaw)
    }) ?? country.provinces.first else { return nil }

    let city = province.cities.first(where: {
      fuzzyEqual($0.name, cityRaw) || fuzzyEqual($0.name, provinceRaw)
    }) ?? province.cities.first

    guard let city else { return nil }

    let district = city.districts.first(where: { fuzzyEqual($0, districtRaw) })
      ?? city.districts.first
      ?? "—"

    return MagicFaceRegionSelection(
      country: country.name,
      province: province.name,
      city: city.name,
      district: district
    )
  }

  private static func normalizedCountryName(_ country: String?, isoCode: String?) -> String {
    let code = (isoCode ?? "").uppercased()
    if code == "CN" || country == "中国" || country == "China" { return "中国" }
    if code == "JP" || country == "日本" || country == "Japan" { return "日本" }
    if code == "US" || country == "美国" || country == "United States" { return "美国" }
    if code == "GB" || country == "英国" || country == "United Kingdom" { return "英国" }
    return country?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
      ? country! : "其他"
  }

  private static func normalizedAdminName(_ raw: String, fallback: String) -> String {
    let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty else { return fallback }
    if text.hasSuffix("省") || text.hasSuffix("市") || text.hasSuffix("区")
      || text.contains("自治区") || text.contains("特别行政区") {
      return text
    }
    if text.count <= 3 { return text + "市" }
    return text
  }

  private static func normalizedCityName(_ raw: String, fallback: String) -> String {
    let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty else { return fallback }
    if text.hasSuffix("市") || text.hasSuffix("县") || text.hasSuffix("区") { return text }
    return text + "市"
  }

  private static func fuzzyEqual(_ lhs: String, _ rhs: String) -> Bool {
    let a = normalizeRegionToken(lhs)
    let b = normalizeRegionToken(rhs)
    guard !a.isEmpty, !b.isEmpty else { return false }
    return a == b || a.contains(b) || b.contains(a)
  }

  private static func normalizeRegionToken(_ text: String) -> String {
    text
      .replacingOccurrences(of: "省", with: "")
      .replacingOccurrences(of: "市", with: "")
      .replacingOccurrences(of: "区", with: "")
      .replacingOccurrences(of: "县", with: "")
      .replacingOccurrences(of: "自治区", with: "")
      .replacingOccurrences(of: "特别行政区", with: "")
      .replacingOccurrences(of: "壮族", with: "")
      .replacingOccurrences(of: "回族", with: "")
      .replacingOccurrences(of: "维吾尔", with: "")
      .trimmingCharacters(in: .whitespacesAndNewlines)
  }

  /// 兼容旧版仅存城市名的数据，如「北京市」「日本东京」。
  static func matchLegacyCity(_ text: String) -> MagicFaceRegionSelection? {
    for country in countries {
      for province in country.provinces {
        for city in province.cities {
          if text == city.name || text.hasSuffix(city.name) || text.contains(city.name) {
            return MagicFaceRegionSelection(
              country: country.name,
              province: province.name,
              city: city.name,
              district: city.districts.first ?? "—"
            )
          }
        }
      }
    }
    if text.contains("东京") || text.contains("日本") {
      return MagicFaceRegionSelection(country: "日本", province: "关东地方", city: "东京都", district: "千代田区")
    }
    if text.contains("纽约") {
      return MagicFaceRegionSelection(country: "美国", province: "纽约州", city: "纽约市", district: "曼哈顿区")
    }
    if text.contains("洛杉矶") {
      return MagicFaceRegionSelection(country: "美国", province: "加利福尼亚州", city: "洛杉矶", district: "—")
    }
    if text.contains("伦敦") {
      return MagicFaceRegionSelection(country: "英国", province: "英格兰", city: "伦敦", district: "—")
    }
    return nil
  }

  // MARK: - 中国（省市区）

  private static let china = MagicFaceRegionCountry(
    name: "中国",
    defaultTimezone: "UTC+8 北京时间",
    provinces: [
      municipality("北京市", districts: ["东城区", "西城区", "朝阳区", "海淀区", "丰台区", "石景山区", "通州区", "顺义区", "昌平区", "大兴区"]),
      municipality("天津市", districts: ["和平区", "河东区", "河西区", "南开区", "河北区", "红桥区", "滨海新区", "武清区", "宝坻区"]),
      municipality("上海市", districts: ["黄浦区", "徐汇区", "长宁区", "静安区", "普陀区", "虹口区", "杨浦区", "浦东新区", "闵行区", "宝山区", "嘉定区", "松江区"]),
      municipality("重庆市", districts: ["渝中区", "江北区", "南岸区", "九龙坡区", "沙坪坝区", "渝北区", "巴南区", "北碚区"]),
      province("河北省", cities: [
        city("石家庄市", ["长安区", "桥西区", "新华区", "裕华区", "鹿泉区"]),
        city("唐山市", ["路北区", "路南区", "丰南区", "曹妃甸区"]),
        city("保定市", ["竞秀区", "莲池区", "涿州市"]),
      ]),
      province("山西省", cities: [
        city("太原市", ["小店区", "迎泽区", "杏花岭区", "万柏林区"]),
        city("大同市", ["平城区", "云冈区"]),
      ]),
      province("辽宁省", cities: [
        city("沈阳市", ["和平区", "沈河区", "皇姑区", "铁西区", "浑南区"]),
        city("大连市", ["中山区", "西岗区", "沙河口区", "甘井子区"]),
      ]),
      province("吉林省", cities: [
        city("长春市", ["南关区", "宽城区", "朝阳区", "绿园区"]),
        city("吉林市", ["船营区", "昌邑区", "龙潭区"]),
      ]),
      province("黑龙江省", cities: [
        city("哈尔滨市", ["道里区", "南岗区", "道外区", "香坊区"]),
        city("齐齐哈尔市", ["龙沙区", "建华区"]),
      ]),
      province("江苏省", cities: [
        city("南京市", ["玄武区", "秦淮区", "建邺区", "鼓楼区", "栖霞区", "江宁区"]),
        city("苏州市", ["姑苏区", "虎丘区", "吴中区", "相城区", "吴江区"]),
        city("无锡市", ["梁溪区", "滨湖区", "新吴区"]),
      ]),
      province("浙江省", cities: [
        city("杭州市", ["上城区", "拱墅区", "西湖区", "滨江区", "余杭区", "萧山区"]),
        city("宁波市", ["海曙区", "江北区", "鄞州区", "镇海区"]),
        city("温州市", ["鹿城区", "龙湾区", "瓯海区"]),
      ]),
      province("安徽省", cities: [
        city("合肥市", ["瑶海区", "庐阳区", "蜀山区", "包河区"]),
        city("芜湖市", ["镜湖区", "弋江区"]),
      ]),
      province("福建省", cities: [
        city("福州市", ["鼓楼区", "台江区", "仓山区", "晋安区"]),
        city("厦门市", ["思明区", "湖里区", "集美区", "海沧区", "同安区"]),
      ]),
      province("江西省", cities: [
        city("南昌市", ["东湖区", "西湖区", "青云谱区", "红谷滩区"]),
        city("赣州市", ["章贡区", "南康区"]),
      ]),
      province("山东省", cities: [
        city("济南市", ["历下区", "市中区", "槐荫区", "天桥区", "历城区"]),
        city("青岛市", ["市南区", "市北区", "黄岛区", "崂山区", "城阳区"]),
      ]),
      province("河南省", cities: [
        city("郑州市", ["中原区", "二七区", "金水区", "管城回族区", "惠济区"]),
        city("洛阳市", ["老城区", "西工区", "涧西区"]),
      ]),
      province("湖北省", cities: [
        city("武汉市", ["江岸区", "江汉区", "硚口区", "汉阳区", "武昌区", "洪山区", "东湖高新区"]),
        city("宜昌市", ["西陵区", "伍家岗区"]),
      ]),
      province("湖南省", cities: [
        city("长沙市", ["芙蓉区", "天心区", "岳麓区", "开福区", "雨花区"]),
        city("株洲市", ["荷塘区", "芦淞区"]),
      ]),
      province("广东省", cities: [
        city("广州市", ["荔湾区", "越秀区", "海珠区", "天河区", "白云区", "黄埔区", "番禺区", "南沙区"]),
        city("深圳市", ["罗湖区", "福田区", "南山区", "宝安区", "龙岗区", "龙华区", "坪山区"]),
        city("珠海市", ["香洲区", "斗门区", "金湾区"]),
        city("佛山市", ["禅城区", "南海区", "顺德区"]),
        city("东莞市", ["东城街道", "南城街道", "万江街道", "莞城街道"]),
      ]),
      province("海南省", cities: [
        city("海口市", ["秀英区", "龙华区", "琼山区", "美兰区"]),
        city("三亚市", ["海棠区", "吉阳区", "天涯区", "崖州区"]),
      ]),
      province("四川省", cities: [
        city("成都市", ["锦江区", "青羊区", "金牛区", "武侯区", "成华区", "龙泉驿区", "双流区", "高新区"]),
        city("绵阳市", ["涪城区", "游仙区"]),
      ]),
      province("贵州省", cities: [
        city("贵阳市", ["南明区", "云岩区", "花溪区", "观山湖区"]),
      ]),
      province("云南省", cities: [
        city("昆明市", ["五华区", "盘龙区", "官渡区", "西山区"]),
      ]),
      province("陕西省", cities: [
        city("西安市", ["新城区", "碑林区", "莲湖区", "雁塔区", "未央区", "长安区"]),
      ]),
      province("甘肃省", cities: [
        city("兰州市", ["城关区", "七里河区", "西固区", "安宁区"]),
      ]),
      province("青海省", cities: [
        city("西宁市", ["城东区", "城中区", "城西区", "城北区"]),
      ]),
      province("台湾省", cities: [
        city("台北市", ["中正区", "大安区", "信义区", "士林区"]),
        city("高雄市", ["苓雅区", "左营区", "凤山区"]),
      ]),
      province("内蒙古自治区", cities: [
        city("呼和浩特市", ["新城区", "回民区", "玉泉区", "赛罕区"]),
        city("包头市", ["东河区", "昆都仑区", "青山区"]),
      ]),
      province("广西壮族自治区", cities: [
        city("南宁市", ["兴宁区", "青秀区", "江南区", "西乡塘区"]),
        city("桂林市", ["秀峰区", "叠彩区", "象山区"]),
      ]),
      province("西藏自治区", cities: [
        city("拉萨市", ["城关区", "堆龙德庆区", "达孜区"]),
      ]),
      province("宁夏回族自治区", cities: [
        city("银川市", ["兴庆区", "西夏区", "金凤区"]),
      ]),
      province("新疆维吾尔自治区", cities: [
        city("乌鲁木齐市", ["天山区", "沙依巴克区", "新市区", "水磨沟区"]),
      ]),
      province("香港特别行政区", cities: [
        city("香港", ["中西区", "湾仔区", "东区", "南区", "油尖旺区", "九龙城区", "观塘区", "沙田区", "荃湾区"]),
      ]),
      province("澳门特别行政区", cities: [
        city("澳门", ["花地玛堂区", "圣安多尼堂区", "望德堂区", "风顺堂区", "嘉模堂区"]),
      ]),
    ]
  )

  // MARK: - 海外

  private static let japan = MagicFaceRegionCountry(
    name: "日本",
    defaultTimezone: "UTC+9 东京时间",
    provinces: [
      province("关东地方", cities: [
        city("东京都", ["千代田区", "中央区", "港区", "新宿区", "涩谷区", "品川区", "目黑区", "世田谷区"]),
        city("神奈川县", ["横滨市", "川崎市"]),
      ]),
      province("关西地方", cities: [
        city("大阪府", ["大阪市", "堺市"]),
        city("京都府", ["京都市"]),
      ]),
    ]
  )

  private static let unitedStates = MagicFaceRegionCountry(
    name: "美国",
    defaultTimezone: "UTC-5 纽约时间",
    provinces: [
      province("纽约州", cities: [
        city("纽约市", ["曼哈顿区", "布鲁克林区", "皇后区", "布朗克斯区"]),
      ]),
      province("加利福尼亚州", cities: [
        city("洛杉矶", ["—"]),
        city("旧金山", ["—"]),
        city("圣迭戈", ["—"]),
      ]),
      province("华盛顿州", cities: [
        city("西雅图", ["—"]),
      ]),
    ]
  )

  private static let unitedKingdom = MagicFaceRegionCountry(
    name: "英国",
    defaultTimezone: "UTC+0 格林威治时间",
    provinces: [
      province("英格兰", cities: [
        city("伦敦", ["—"]),
        city("曼彻斯特", ["—"]),
        city("伯明翰", ["—"]),
      ]),
      province("苏格兰", cities: [
        city("爱丁堡", ["—"]),
        city("格拉斯哥", ["—"]),
      ]),
    ]
  )

  private static let other = MagicFaceRegionCountry(
    name: "其他",
    defaultTimezone: "UTC+8 北京时间",
    provinces: [
      province("其他地区", cities: [
        city("其他城市", ["—"]),
      ]),
    ]
  )

  // MARK: - Builders

  private static func municipality(_ name: String, districts: [String]) -> MagicFaceRegionProvince {
    MagicFaceRegionProvince(name: name, cities: [MagicFaceRegionCity(name: name, districts: districts)])
  }

  private static func province(_ name: String, cities: [MagicFaceRegionCity]) -> MagicFaceRegionProvince {
    MagicFaceRegionProvince(name: name, cities: cities)
  }

  private static func city(_ name: String, _ districts: [String]) -> MagicFaceRegionCity {
    MagicFaceRegionCity(name: name, districts: districts)
  }
}
