import SwiftUI

/// 国家 → 省 → 市 → 区 四级联动滚轮选择器。
struct MagicFaceRegionPickerView: View {
  @Binding var selection: MagicFaceRegionSelection

  private var country: MagicFaceRegionCountry? {
    MagicFaceRegionCatalog.country(named: selection.country)
  }

  private var province: MagicFaceRegionProvince? {
    country?.provinces.first { $0.name == selection.province }
  }

  private var city: MagicFaceRegionCity? {
    province?.cities.first { $0.name == selection.city }
  }

  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 0) {
        regionColumn(title: "国家", options: MagicFaceRegionCatalog.countries.map(\.name), selection: selection.country) { value in
          guard let picked = MagicFaceRegionCatalog.country(named: value) else { return }
          let province = picked.provinces[0]
          let city = province.cities[0]
          selection = MagicFaceRegionSelection(
            country: picked.name,
            province: province.name,
            city: city.name,
            district: city.districts[0]
          )
        }

        regionColumn(title: "省/州", options: country?.provinces.map(\.name) ?? [], selection: selection.province) { value in
          guard let picked = country?.provinces.first(where: { $0.name == value }) else { return }
          let city = picked.cities[0]
          selection.country = country?.name ?? selection.country
          selection.province = picked.name
          selection.city = city.name
          selection.district = city.districts[0]
        }

        regionColumn(title: "市", options: province?.cities.map(\.name) ?? [], selection: selection.city) { value in
          guard let picked = province?.cities.first(where: { $0.name == value }) else { return }
          selection.city = picked.name
          selection.district = picked.districts[0]
        }

        regionColumn(title: "区", options: city?.districts ?? [], selection: selection.district) { value in
          selection.district = value
        }
      }
      .frame(height: 216)
    }
  }

  private func regionColumn(
    title: String,
    options: [String],
    selection: String,
    onSelect: @escaping (String) -> Void
  ) -> some View {
    VStack(spacing: 4) {
      Text(title)
        .font(.system(size: 12, weight: .medium))
        .foregroundColor(MagicFaceTheme.textCaption)
      Picker(title, selection: Binding(
        get: {
          options.contains(selection) ? selection : (options.first ?? "")
        },
        set: { onSelect($0) }
      )) {
        ForEach(options, id: \.self) { option in
          Text(option).tag(option)
        }
      }
      .pickerStyle(.wheel)
      .labelsHidden()
      .frame(maxWidth: .infinity)
    }
  }
}
