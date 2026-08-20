/// Address form data: Countries, States, Phone Codes, and Flags
/// Dynamic form configurations for each country

class AddressData {
  static const List<CountryData> countries = [
    CountryData(
      code: 'US',
      name: 'United States',
      flag: '🇺🇸',
      phoneCode: '+1',
      phoneMaxLength: 10,
      states: [
        'Alabama', 'Alaska', 'Arizona', 'Arkansas', 'California', 'Colorado',
        'Connecticut', 'Delaware', 'Florida', 'Georgia', 'Hawaii', 'Idaho',
        'Illinois', 'Indiana', 'Iowa', 'Kansas', 'Kentucky', 'Louisiana',
        'Maine', 'Maryland', 'Massachusetts', 'Michigan', 'Minnesota',
        'Mississippi', 'Missouri', 'Montana', 'Nebraska', 'Nevada',
        'New Hampshire', 'New Jersey', 'New Mexico', 'New York',
        'North Carolina', 'North Dakota', 'Ohio', 'Oklahoma', 'Oregon',
        'Pennsylvania', 'Rhode Island', 'South Carolina', 'South Dakota',
        'Tennessee', 'Texas', 'Utah', 'Vermont', 'Virginia', 'Washington',
        'West Virginia', 'Wisconsin', 'Wyoming',
      ],
      formConfig: AddressFormConfig(
        postalLabel: 'ZIP code',
        stateLabel: 'State',
        cityLabel: 'City',
        addressLabel: 'Street Address',
        hasDistrict: false,
        postalRequired: true,
        postalPattern: r'^\d{5}(-\d{4})?$',
        postalHint: '10001',
        nameAsSingleField: false,
        fieldOrder: ['name', 'address', 'address2', 'city_state', 'postal', 'phone'],
      ),
    ),
    CountryData(
      code: 'CN',
      name: 'China',
      flag: '🇨🇳',
      phoneCode: '+86',
      phoneMaxLength: 11,
      states: [
        'Beijing', 'Shanghai', 'Tianjin', 'Chongqing', 'Guangdong', 'Jiangsu',
        'Shandong', 'Zhejiang', 'Henan', 'Sichuan', 'Hubei', 'Hunan', 'Anhui',
        'Fujian', 'Hebei', 'Shaanxi', 'Liaoning', 'Jiangxi', 'Guangxi',
        'Heilongjiang', 'Yunnan', 'Shanxi', 'Guizhou', 'Inner Mongolia',
        'Xinjiang', 'Gansu', 'Jilin', 'Hainan', 'Tibet', 'Ningxia', 'Qinghai',
      ],
      formConfig: AddressFormConfig(
        postalLabel: 'Postal code',
        stateLabel: 'Province',
        cityLabel: 'City',
        districtLabel: 'District',
        addressLabel: 'Detailed Address',
        hasDistrict: true,
        postalRequired: false,
        postalPattern: r'^\d{6}$',
        postalHint: '100000',
        nameAsSingleField: true,
        fieldOrder: ['name', 'phone', 'province_city', 'district', 'address', 'postal'],
      ),
    ),
    CountryData(
      code: 'TW',
      name: 'Taiwan',
      flag: '🇹🇼',
      phoneCode: '+886',
      phoneMaxLength: 9,
      states: [
        'Taipei City', 'New Taipei City', 'Taoyuan City', 'Taichung City',
        'Tainan City', 'Kaohsiung City', 'Keelung City', 'Hsinchu City',
        'Chiayi City', 'Hsinchu County', 'Miaoli County', 'Changhua County',
        'Nantou County', 'Yunlin County', 'Chiayi County', 'Pingtung County',
        'Yilan County', 'Hualien County', 'Taitung County', 'Penghu County',
        'Kinmen County', 'Lienchiang County',
      ],
      formConfig: AddressFormConfig(
        postalLabel: 'Postal Code',
        stateLabel: 'City/County',
        cityLabel: 'District',
        addressLabel: 'Address',
        hasDistrict: true,
        postalRequired: false,
        postalPattern: r'^\d{3,5}$',
        postalHint: '100',
        nameAsSingleField: false,
        fieldOrder: ['postal', 'state', 'city', 'address', 'name', 'phone'],
      ),
    ),
    CountryData(
      code: 'GB',
      name: 'United Kingdom',
      flag: '🇬🇧',
      phoneCode: '+44',
      phoneMaxLength: 10,
      states: [
        'England', 'Scotland', 'Wales', 'Northern Ireland',
      ],
      formConfig: AddressFormConfig(
        postalLabel: 'Postcode',
        stateLabel: 'Region',
        cityLabel: 'City / Locality',
        addressLabel: 'Address',
        hasDistrict: false,
        postalRequired: true,
        postalPattern: r'^[A-Za-z]{1,2}\d[A-Za-z\d]?\s?\d[A-Za-z]{2}$',
        postalHint: 'SW1A 2AA',
        nameAsSingleField: false,
        showState: true,
        fieldOrder: ['name', 'address', 'address2', 'state', 'city', 'postal', 'phone'],
      ),
    ),
    CountryData(
      code: 'AU',
      name: 'Australia',
      flag: '🇦🇺',
      phoneCode: '+61',
      phoneMaxLength: 9,
      states: [
        'New South Wales',
        'Victoria',
        'Queensland',
        'South Australia',
        'Western Australia',
        'Tasmania',
        'Australian Capital Territory',
        'Northern Territory',
      ],
      formConfig: AddressFormConfig(
        postalLabel: 'Postcode',
        stateLabel: 'State / Territory',
        cityLabel: 'Suburb / City',
        addressLabel: 'Address',
        hasDistrict: false,
        postalRequired: true,
        postalPattern: r'^\d{4}$',
        postalHint: '2000',
        nameAsSingleField: false,
        showState: true,
        fieldOrder: ['name', 'address', 'address2', 'city_state', 'postal', 'phone'],
      ),
    ),
    CountryData(
      code: 'HK',
      name: 'Hong Kong',
      flag: '🇭🇰',
      phoneCode: '+852',
      phoneMaxLength: 8,
      states: [
        'Hong Kong Island', 'Kowloon', 'New Territories',
      ],
      formConfig: AddressFormConfig(
        postalLabel: 'Postal Code',
        stateLabel: 'Region',
        cityLabel: 'District',
        addressLabel: 'Address (Flat, Floor, Building, Street)',
        hasDistrict: true,
        postalRequired: false,
        postalPattern: r'.*', // No standard format in HK
        postalHint: 'Optional',
        nameAsSingleField: false,
        showState: true,
        fieldOrder: ['address', 'city', 'state', 'name', 'phone'],
      ),
    ),
    CountryData(
      code: 'SG',
      name: 'Singapore',
      flag: '🇸🇬',
      phoneCode: '+65',
      phoneMaxLength: 8,
      states: [], // City-state, no subdivisions
      formConfig: AddressFormConfig(
        postalLabel: 'Postal Code',
        stateLabel: 'Area',
        cityLabel: 'City',
        addressLabel: 'Address (Block, Street, Unit)',
        hasDistrict: false,
        postalRequired: true,
        postalPattern: r'^\d{6}$',
        postalHint: '238801',
        nameAsSingleField: false,
        showState: false,
        fieldOrder: ['address', 'postal', 'name', 'phone'],
      ),
    ),
    CountryData(
      code: 'MY',
      name: 'Malaysia',
      flag: '🇲🇾',
      phoneCode: '+60',
      phoneMaxLength: 10,
      states: [
        'Johor', 'Kedah', 'Kelantan', 'Malacca', 'Negeri Sembilan', 'Pahang',
        'Penang', 'Perak', 'Perlis', 'Sabah', 'Sarawak', 'Selangor',
        'Terengganu', 'Kuala Lumpur', 'Labuan', 'Putrajaya',
      ],
      formConfig: AddressFormConfig(
        postalLabel: 'Postcode',
        stateLabel: 'State',
        cityLabel: 'City',
        addressLabel: 'Address',
        hasDistrict: false,
        postalRequired: true,
        postalPattern: r'^\d{5}$',
        postalHint: '50000',
        nameAsSingleField: false,
        fieldOrder: ['name', 'address', 'city_state', 'postal', 'phone'],
      ),
    ),
  ];

  /// China Province → City → District data
  static const Map<String, ChinaProvince> chinaRegions = {
    'Beijing': ChinaProvince(
      name: 'Beijing',
      cities: {
        'Beijing': ['Dongcheng', 'Xicheng', 'Chaoyang', 'Fengtai', 'Shijingshan', 'Haidian', 'Mentougou', 'Fangshan', 'Tongzhou', 'Shunyi', 'Changping', 'Daxing', 'Huairou', 'Pinggu', 'Miyun', 'Yanqing'],
      },
    ),
    'Shanghai': ChinaProvince(
      name: 'Shanghai',
      cities: {
        'Shanghai': ['Huangpu', 'Xuhui', 'Changning', 'Jing\'an', 'Putuo', 'Hongkou', 'Yangpu', 'Minhang', 'Baoshan', 'Jiading', 'Pudong', 'Jinshan', 'Songjiang', 'Qingpu', 'Fengxian', 'Chongming'],
      },
    ),
    'Guangdong': ChinaProvince(
      name: 'Guangdong',
      cities: {
        'Guangzhou': ['Liwan', 'Yuexiu', 'Haizhu', 'Tianhe', 'Baiyun', 'Huangpu', 'Panyu', 'Huadu', 'Nansha', 'Conghua', 'Zengcheng'],
        'Shenzhen': ['Luohu', 'Futian', 'Nanshan', 'Bao\'an', 'Longgang', 'Yantian', 'Longhua', 'Pingshan', 'Guangming', 'Dapeng'],
        'Dongguan': ['Dongguan City'],
        'Foshan': ['Chancheng', 'Nanhai', 'Shunde', 'Sanshui', 'Gaoming'],
        'Zhuhai': ['Xiangzhou', 'Doumen', 'Jinwan'],
      },
    ),
    'Zhejiang': ChinaProvince(
      name: 'Zhejiang',
      cities: {
        'Hangzhou': ['Shangcheng', 'Xiacheng', 'Jianggan', 'Gongshu', 'Xihu', 'Binjiang', 'Xiaoshan', 'Yuhang', 'Fuyang', 'Lin\'an', 'Tonglu', 'Chun\'an', 'Jiande'],
        'Ningbo': ['Haishu', 'Jiangbei', 'Beilun', 'Zhenhai', 'Yinzhou', 'Fenghua', 'Cixi', 'Yuyao', 'Xiangshan', 'Ninghai'],
        'Wenzhou': ['Lucheng', 'Longwan', 'Ouhai', 'Dongtou', 'Yongjia', 'Pingyang', 'Cangnan', 'Wencheng', 'Taishun', 'Ruian', 'Yueqing'],
      },
    ),
    'Jiangsu': ChinaProvince(
      name: 'Jiangsu',
      cities: {
        'Nanjing': ['Xuanwu', 'Qinhuai', 'Jianye', 'Gulou', 'Pukou', 'Qixia', 'Yuhuatai', 'Jiangning', 'Liuhe', 'Lishui', 'Gaochun'],
        'Suzhou': ['Gusu', 'Huqiu', 'Wuzhong', 'Xiangcheng', 'Wujiang', 'Kunshan', 'Changshu', 'Taicang', 'Zhangjiagang'],
        'Wuxi': ['Liangxi', 'Xishan', 'Huishan', 'Binhu', 'Xinwu', 'Jiangyin', 'Yixing'],
      },
    ),
    'Sichuan': ChinaProvince(
      name: 'Sichuan',
      cities: {
        'Chengdu': ['Jinjiang', 'Qingyang', 'Jinniu', 'Wuhou', 'Chenghua', 'Longquanyi', 'Qingbaijiang', 'Xindu', 'Wenjiang', 'Shuangliu', 'Pidu', 'Xinjin'],
        'Mianyang': ['Fucheng', 'Youxian', 'Anzhou', 'Jiangyou'],
      },
    ),
    'Hubei': ChinaProvince(
      name: 'Hubei',
      cities: {
        'Wuhan': ['Jiang\'an', 'Jianghan', 'Qiaokou', 'Hanyang', 'Wuchang', 'Qingshan', 'Hongshan', 'Dongxihu', 'Hannan', 'Caidian', 'Jiangxia', 'Huangpi', 'Xinzhou'],
      },
    ),
    'Tianjin': ChinaProvince(
      name: 'Tianjin',
      cities: {
        'Tianjin': ['Heping', 'Hedong', 'Hexi', 'Nankai', 'Hebei', 'Hongqiao', 'Binhai', 'Dongli', 'Xiqing', 'Jinnan', 'Beichen', 'Wuqing', 'Baodi', 'Jizhou', 'Ninghe', 'Jinghai'],
      },
    ),
    'Chongqing': ChinaProvince(
      name: 'Chongqing',
      cities: {
        'Chongqing': ['Yuzhong', 'Dadukou', 'Jiangbei', 'Shapingba', 'Jiulongpo', 'Nan\'an', 'Beibei', 'Yubei', 'Ba\'nan', 'Changshou', 'Jiangjin', 'Hechuan', 'Yongchuan', 'Nanchuan', 'Qijiang', 'Dazu', 'Bishan', 'Tongliang', 'Tongnan', 'Rongchang', 'Kaizhou', 'Liangping', 'Wulong'],
      },
    ),
  };

  static CountryData? getCountry(String code) {
    try {
      return countries.firstWhere((c) => c.code == code);
    } catch (_) {
      return null;
    }
  }

  static CountryData get defaultCountry => getCountry('US') ?? countries.first;
  
  /// Get cities for a China province
  static List<String> getChinaCities(String province) {
    return chinaRegions[province]?.cities.keys.toList() ?? [];
  }
  
  /// Get districts for a China city
  static List<String> getChinaDistricts(String province, String city) {
    return chinaRegions[province]?.cities[city] ?? [];
  }

  /// UK region (nation) → major localities / counties / cities
  static const Map<String, List<String>> ukRegions = {
    'England': [
      'London',
      'Greater Manchester',
      'West Midlands',
      'West Yorkshire',
      'Merseyside',
      'South Yorkshire',
      'Tyne and Wear',
      'Bristol',
      'Nottingham',
      'Leicester',
      'Coventry',
      'Bradford',
      'Stoke-on-Trent',
      'Wolverhampton',
      'Plymouth',
      'Derby',
      'Southampton',
      'Portsmouth',
      'Reading',
      'Northampton',
      'Luton',
      'Bolton',
      'Bournemouth',
      'Norwich',
      'Swindon',
      'Milton Keynes',
      'Peterborough',
      'Cambridge',
      'Oxford',
      'Brighton and Hove',
      'York',
      'Blackpool',
      'Middlesbrough',
      'Ipswich',
      'Other',
    ],
    'Scotland': [
      'Glasgow',
      'Edinburgh',
      'Aberdeen',
      'Dundee',
      'Inverness',
      'Perth',
      'Stirling',
      'Paisley',
      'East Kilbride',
      'Livingston',
      'Hamilton',
      'Cumbernauld',
      'Kirkcaldy',
      'Ayr',
      'Kilmarnock',
      'Other',
    ],
    'Wales': [
      'Cardiff',
      'Swansea',
      'Newport',
      'Wrexham',
      'Barry',
      'Neath',
      'Cwmbran',
      'Bridgend',
      'Llanelli',
      'Merthyr Tydfil',
      'Caerphilly',
      'Port Talbot',
      'Aberystwyth',
      'Bangor',
      'Other',
    ],
    'Northern Ireland': [
      'Belfast',
      'Derry / Londonderry',
      'Lisburn',
      'Newry',
      'Bangor',
      'Craigavon',
      'Castlereagh',
      'Ballymena',
      'Newtownabbey',
      'Carrickfergus',
      'Coleraine',
      'Omagh',
      'Larne',
      'Armagh',
      'Other',
    ],
  };

  /// Get localities for a UK region (England / Scotland / Wales / NI)
  static List<String> getUkLocalities(String region) {
    return ukRegions[region] ?? [];
  }
}

class CountryData {
  final String code;
  final String name;
  final String flag;
  final String phoneCode;
  final int phoneMaxLength;
  final List<String> states;
  final AddressFormConfig formConfig;

  const CountryData({
    required this.code,
    required this.name,
    required this.flag,
    required this.phoneCode,
    required this.phoneMaxLength,
    required this.states,
    required this.formConfig,
  });

  Map<String, dynamic> toMap() => {
    'code': code,
    'name': name,
    'flag': flag,
    'phone_code': phoneCode,
    'phone_max_length': phoneMaxLength,
    'states': states,
  };
}

/// Configuration for country-specific address forms
class AddressFormConfig {
  final String postalLabel;
  final String stateLabel;
  final String cityLabel;
  final String? districtLabel;
  final String addressLabel;
  final bool hasDistrict;
  final bool postalRequired;
  final String postalPattern;
  final String postalHint;
  final bool nameAsSingleField;
  final bool showState;
  final List<String> fieldOrder;

  const AddressFormConfig({
    required this.postalLabel,
    required this.stateLabel,
    required this.cityLabel,
    this.districtLabel,
    required this.addressLabel,
    required this.hasDistrict,
    required this.postalRequired,
    required this.postalPattern,
    required this.postalHint,
    required this.nameAsSingleField,
    this.showState = true,
    required this.fieldOrder,
  });
}

/// China province data with cities and districts
class ChinaProvince {
  final String name;
  final Map<String, List<String>> cities; // city -> districts

  const ChinaProvince({
    required this.name,
    required this.cities,
  });
}
