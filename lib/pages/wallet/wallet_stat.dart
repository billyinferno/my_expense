import 'package:material_ui/material_ui.dart';
import 'package:my_expense/_index.g.dart';
import 'package:my_expense/utils/icon/my_ionicons.dart';

enum WalletDataType {
  monthly, yearly
}

class WalletStatPage extends StatefulWidget {
  final Object? wallet;
  const WalletStatPage({super.key, required this.wallet});

  @override
  State<WalletStatPage> createState() => _WalletStatPageState();
}

class _WalletStatPageState extends State<WalletStatPage> {
  final WalletHTTPService _walletHTTP = WalletHTTPService();
  final Map<WalletDataType, TypeSlideItem> _dataItems = {
    WalletDataType.monthly: TypeSlideItem(
      color: accentColors[2],
      text: "Monthly",
    ),
    WalletDataType.yearly: TypeSlideItem(
      color: accentColors[6],
      text: "Yearly",
    ),
  };

  final List<Color> _chartColors = [accentColors[5], accentColors[0], accentColors[2]];

  bool _sortAscending = true;
  late WalletModel _wallet;
  late Future<bool> _getData;
  late List<WalletStatModel> _walletStat;
  late List<WalletStatModel> _origWalletStatMonthly;
  late List<WalletStatModel> _origWalletStatYearly;

  late List<Map<String, double>> _walletLineChartData;
  late List<Map<String, double>> _walletLineChartDataMonthly;
  late List<Map<String, double>> _walletLineChartDataYearly;

  late DateTime _minDate;
  late DateTime _maxDate;
  late Map<DateTime, WalletStatModel> _walletDateRange;
  late int _dateOffset;
  late double _maxAmount;
  late double _maxAmountMonthly;
  late double _maxAmountYearly;
  late double _totalIncome;
  late int _countIncome;
  late double _totalExpense;
  late int _countExpense;

  late WalletDataType _dataType;

  @override
  void initState() {
    super.initState();
    
    // get the wallet data
    _wallet = widget.wallet as WalletModel;

    // init the wallet list into empty list
    _walletStat = [];
    _origWalletStatMonthly = [];
    _origWalletStatYearly = [];

    // set the wallet line data into empty array
    _walletLineChartData = [];
    _walletLineChartDataMonthly = [];
    _walletLineChartDataYearly = [];

    _dateOffset = 0;

    // set the min and max date as 1 day before of max date which is today
    _walletDateRange = {};
    _minDate = DateTime.now().add(const Duration(days: -1));
    _maxDate = DateTime.now();
    _totalIncome = 0;
    _countIncome = 0;
    _totalExpense = 0;
    _countExpense = 0;

    // init the graph type data
    _dataType = WalletDataType.monthly;

    // get the data from API
    _getData = _getWalletStatData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Center(child: Text(_wallet.name)),
        leading: IconButton(
          icon: Icon(MyIonicons(MyIoniconsData.close).data, color: textColor),
          onPressed: (() {
            Navigator.pop(context);
          }),
        ),
        actions: <Widget>[
          SortIcon(
            asc: _sortAscending,
            onPress: () {
              setState(() {                
                // set the sorting to inverse
                _sortAscending = !_sortAscending;
                _sortWalletStat();
              });
            },
          ),
        ],
      ),
      body: _generateBody(),
    );
  }

  Widget _generateBody() {
    return FutureBuilder(
      future: _getData,
      builder: ((context, snapshot) {
        if (snapshot.hasError) {
          return CommonErrorPage(
            isNeedScaffold: false,
            errorText: snapshot.error.toString(),
          );
        }
        else if (snapshot.hasData) {
          return MySafeArea(
            child: _generateBarChart()
          );
        }
        else {
          return CommonLoadingPage(
            isNeedScaffold: false,
            loadingText: "Load wallet data...",
          );
        }
      }),
    );
  }

  Widget _generateBarChart() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.start,
      children: <Widget>[
        const SizedBox(height: 10,),
        Center(
          child: SizedBox(
            width: (100 * _dataItems.length).toDouble(),
            child: TypeSlide<WalletDataType>(
              onValueChanged: (value) {
                setState(() {
                  _dataType = value;
                  _dataSelection();
                });
              },
              items: _dataItems,
              initialItem: WalletDataType.monthly,
            ),
          ),
        ),
        const SizedBox(height: 10,),
        MultiLineChart(
          data: _walletLineChartData,
          color: _chartColors,
          legend: const ["Net Worth", "Income", "Expense"],
          height: 200,
          dateOffset: _dateOffset,
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
          width: double.infinity,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: <Widget>[
              SummaryBox(
                color: accentColors[0],
                text: "Income",
                value: Globals.fCCY.format(_totalIncome),
                count: _countIncome,
              ),
              const SizedBox(width: 10,),
              SummaryBox(
                color: accentColors[2],
                text: "Expense",
                value: Globals.fCCY.format(_totalExpense),
                count: _countExpense
              ),
            ],
          ),
        ),
        const SizedBox(height: 10,),
        Expanded(
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: _walletStat.length,
            itemBuilder: ((context, index) {
              // check if the _walletState value is all 0, if all 0 then we will not display the bar chart
              if ((_walletStat[index].income == 0) && (_walletStat[index].expense == 0)) {
                return SizedBox();
              }
              
              return Container(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
                child: BarStat(
                  income: (_walletStat[index].income ?? 0),
                  expense: (_walletStat[index].expense ?? 0),
                  balance: 0,
                  maxAmount: _maxAmount,
                  date: _walletStat[index].date,
                  dateFormat: (
                    _dataType == WalletDataType.monthly ? Globals.dfyyyyMM : Globals.dfyyyy
                  ),
                  showBalance: false,
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 5,),
      ],
    );
  }

  void _getStatData() {
    Map<String, WalletStatModel> walletStatYearly = {};

    Map<String, double> walletListIncomeMonthly = {};
    Map<String, double> walletListExpenseMonthly = {};
    Map<String, double> walletListTotalMonthly = {};

    Map<String, double> walletListIncomeYearly = {};
    Map<String, double> walletListExpenseYearly = {};
    Map<String, double> walletListTotalYearly = {};

    double total = _wallet.startBalance;
    
    // loop thru _walletStat and get the maximum data
    _maxAmountMonthly = double.negativeInfinity;
    _maxAmountYearly = double.negativeInfinity;

    _walletDateRange.forEach((key, value) {
      // initialize monthly data
      walletListIncomeMonthly[Globals.dfMMyy.formatLocal(key)] = 0;
      walletListExpenseMonthly[Globals.dfMMyy.formatLocal(key)] = 0;
      walletListTotalMonthly[Globals.dfMMyy.formatLocal(key)] = 0;

      // initialize yearly data
      walletListIncomeYearly[Globals.dfyyyy.formatLocal(key)] = 0;
      walletListExpenseYearly[Globals.dfyyyy.formatLocal(key)] = 0;
      walletListTotalYearly[Globals.dfyyyy.formatLocal(key)] = 0;

      // initialize walletStatYearly
      walletStatYearly[Globals.dfyyyy.formatLocal(key)] = WalletStatModel(
        date: DateTime(key.year, 12, 31).toLocal(),
        expense: 0,
        income: 0,
      );
    });

    String key;
    WalletStatModel? prevWalletStat;
    for (WalletStatModel data in _walletStat) {
      // generate the wallet list income, expense, and total
      // monthly data
      key = Globals.dfMMyy.formatLocal(data.date);
      walletListIncomeMonthly[key] = (data.income ?? 0);
      walletListExpenseMonthly[key] = (data.expense ?? 0);

      total += (data.income ?? 0) - (data.expense ?? 0);
      walletListTotalMonthly[key] = total;

      // yearly data
      key = Globals.dfyyyy.formatLocal(data.date);
      walletListIncomeYearly[key] = (walletListIncomeYearly[key] ?? 0) + (data.income ?? 0);
      walletListExpenseYearly[key] = (walletListExpenseYearly[key] ?? 0) + (data.expense ?? 0);
      walletListTotalYearly[key] = total;

      // check for max amount yearly
      if ((walletListIncomeYearly[key] ?? 0) > _maxAmountYearly) {
        _maxAmountYearly = (walletListIncomeYearly[key] ?? 0);
      }
      if ((walletListExpenseYearly[key] ?? 0) > _maxAmountYearly) {
        _maxAmountYearly = (walletListExpenseYearly[key] ?? 0);
      }

      // generate yearly wallet stat model
      prevWalletStat = walletStatYearly[key];
      walletStatYearly[key] = WalletStatModel(
        date: prevWalletStat!.date,
        expense: (prevWalletStat.expense! + (data.expense ?? 0)),
        income: (prevWalletStat.income! + (data.income ?? 0)),
      );

      _totalIncome += data.income!;
      _totalExpense += data.expense!;

      if (data.income! > data.expense!) {
        _countIncome += 1;
      }
      else if (data.income! < data.expense!) {
        _countExpense += 1;
      }

      if (data.income! > _maxAmountMonthly) {
        _maxAmountMonthly = data.income!;
      }
      if (data.expense! > _maxAmountMonthly) {
        _maxAmountMonthly = data.expense!;
      }
    }

    // set the wallet list data to the _walletList data
    // monthly
    _walletLineChartDataMonthly.clear();
    _walletLineChartDataMonthly.add(walletListTotalMonthly);
    _walletLineChartDataMonthly.add(walletListIncomeMonthly);
    _walletLineChartDataMonthly.add(walletListExpenseMonthly);

    // yearly
    _walletLineChartDataYearly.clear();
    _walletLineChartDataYearly.add(walletListTotalYearly);
    _walletLineChartDataYearly.add(walletListIncomeYearly);
    _walletLineChartDataYearly.add(walletListExpenseYearly);

    // generate the wallet stat yearly
    _origWalletStatYearly.clear();
    walletStatYearly.forEach((key, value) {
      _origWalletStatYearly.add(value);
    },);

    // select the data we want to display
    _dataSelection();
  }

  void _dataSelection() {
    if (_dataType == WalletDataType.monthly) {
      _walletLineChartData = _walletLineChartDataMonthly;
      _maxAmount = _maxAmountMonthly;
    }
    else {
      _walletLineChartData = _walletLineChartDataYearly;
      _maxAmount = _maxAmountYearly;
    }

    // calculate date offset
    _dateOffset = 1;
    if (_walletLineChartData[0].isNotEmpty) {
      _dateOffset = _walletLineChartData[0].length ~/ 8;
    }
    if (_dateOffset <= 0) {
      _dateOffset = 1;
    }

    // get the wallet stat
    _sortWalletStat();
  }

  Future<bool> _getWalletStatData() async {
    try {
      // perform the get company detail information here
      await _walletHTTP.getStat(id: _wallet.id).then((resp) {
        // check if the response is empty or not, if empty then throw error
        if (resp.isEmpty) {
          throw 'No data available';
        }

        // generate the response for wallet stat 
        // this we can do by make a map of DateTime and WalletStatModel
        // where we can put the date as the key and the WalletStatModel as the value
        Map<DateTime, WalletStatModel> walletStatMap = {};
        for (WalletStatModel data in resp) {
          walletStatMap[DateTime(data.date.year, data.date.month, 1).toLocal()] = data;
        }

        // once we got the wallet stat map.
        // get the start and end date of the response.
        // we will use this to loop to create the list of wallet stat data based on the wallet stat map.
        // if we don't have the date then we will use previous wallet stat map data to fill the data until we reach the end date.
        _minDate = DateTime(
          resp[0].date.year,
          resp[0].date.month,
          1,
        ).toLocal();
        _maxDate = DateTime(
          resp[resp.length - 1].date.year,
          resp[resp.length - 1].date.month,
          1,
        ).toLocal();

        // get the number of month between start and end date
        int monthDiff = ((_maxDate.year - _minDate.year) * 12) + (_maxDate.month - _minDate.month);

        // loop thru the month diff and generate the wallet stat data based on the wallet stat map
        WalletStatModel? prevWalletStat;
        for (int i = 0; i <= monthDiff; i++) {
          // create the walletStateDataMap key by add the month diff to the start date
          DateTime key = DateTime(_minDate.year, _minDate.month + i, 1).toLocal();

          // check if this key is exists in wallet stat map or not?
          // if exists, then we move the wallet stat map to wallet stat data map.
          // if not exists, then we will move the previous wallet stat map data.
          if (walletStatMap.containsKey(key)) {
            _walletDateRange[key] = walletStatMap[key]!;
            prevWalletStat = walletStatMap[key]!;
          }
          else {
            if (prevWalletStat != null) {
              _walletDateRange[key] = WalletStatModel(
                date: key,
                income: 0,
                expense: 0,
              );
            }
          }
        }

        // once we got the wallet stat map data
        // we will convert wallet stat map data to list and set to the _walletStat and _origWalletStatMonthly
        _walletStat = _walletDateRange.values.toList();
        _origWalletStatMonthly = _walletDateRange.values.toList();

        // get the statistic data
        _getStatData();
      });
    }
    catch(error, stackTrace) {
      Log.error(
        message: "Error when try to get the data from server",
        error: error,
        stackTrace: stackTrace,
      );
      throw 'Error when try to get the data from server';
    }

    return true;
  }

  void _sortWalletStat() {
    _walletStat.clear();
    if (_sortAscending) {
      if (_dataType == WalletDataType.monthly) {
        _walletStat.addAll(_origWalletStatMonthly.toList());
      }
      else {
        _walletStat.addAll(_origWalletStatYearly.toList());
      }
    }
    else {
      if (_dataType == WalletDataType.monthly) {
        _walletStat.addAll(_origWalletStatMonthly.reversed.toList());
      }
      else {
        _walletStat.addAll(_origWalletStatYearly.reversed.toList());
      }
    }
  }
}