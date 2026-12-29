import 'package:auto_size_text/auto_size_text.dart';
import 'package:calendar_date_picker2/calendar_date_picker2.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:my_expense/_index.g.dart';
import 'package:my_expense/pages/transaction/transaction_calculator.dart';
import 'package:my_expense/utils/icon/my_ionicons.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

enum TransactionInputType {
  add, edit
}

class TransactionInputAccount {
  final int id;
  final String name;
  final String type;
  final String ccType;
  final String ccy;

  TransactionInputAccount({
    required this.id,
    required this.name,
    required this.type,
    required this.ccType,
    required this.ccy,
  });
}

class TransactionInput extends StatefulWidget {
  final String title;
  final TransactionInputType type;
  final TransactionInputCallback saveTransaction;
  final TransactionListModel? currentTransaction;
  final DateTime? selectedDate;
  
  const TransactionInput({
    super.key,
    required this.title,
    required this.type,
    required this.saveTransaction,
    this.currentTransaction,
    this.selectedDate
  });

  @override
  State<TransactionInput> createState() => _TransactionInputState();
}

class _TransactionInputState extends State<TransactionInput> {
  final TransactionHTTPService _transactionHTTP = TransactionHTTPService();

  final ScrollController _optionController = ScrollController();
  final ScrollController _autoCompleteController = ScrollController();

  final TextEditingController _nameController  = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _exchangeController = TextEditingController();
  final TextEditingController _repeatController = TextEditingController();
  final TextEditingController _timesController = TextEditingController();

  final FocusNode _nameFocus = FocusNode();

  final Map<String, TypeSlideItem> _txnTypeSlideItem = {
    "expense": TypeSlideItem(
      color: accentColors[2],
      text: "Expense",
      textColor: Colors.white.withValues(alpha: 0.7),
    ),
    "income": TypeSlideItem(
      color: accentColors[0],
      text: "Income",
      textColor: Colors.white.withValues(alpha: 0.7),
    ),
    "transfer": TypeSlideItem(
      color: accentColors[4],
      text: "Transfer",
      textColor: Colors.white.withValues(alpha: 0.7),
    ),
  };

  final Map<String, TypeSlideItem> _txnSingleRepeatItem = {
    "single": TypeSlideItem(
      color: accentColors[0],
      icon: MyIonicons(MyIoniconsData.remove_outline).data,
      iconColor: Colors.white.withValues(alpha: 0.7),
    ),
    "repeat": TypeSlideItem(
      color: accentColors[4],
      icon: MyIonicons(MyIoniconsData.repeat).data,
      iconColor: Colors.white.withValues(alpha: 0.7),
    ),
  };

  final Map<String, TypeSlideItem> _txnCalendarType = {
    "scroll": TypeSlideItem(
      color: accentColors[0],
      icon: MyIonicons(MyIoniconsData.calendar_number).data,
      iconColor: Colors.white.withValues(alpha: 0.7),
    ),
    "calendar": TypeSlideItem(
      color: accentColors[4],
      icon: MyIonicons(MyIoniconsData.calendar).data,
      iconColor: Colors.white.withValues(alpha: 0.7),
    ),
  };

  late UsersMeModel _userMe;

  late DateTime _currentDate;
  final DateTime _todayDate = DateTime(
    DateTime.now().toLocal().year,
    DateTime.now().toLocal().month,
    DateTime.now().toLocal().day
  );
  final Map<String, String> _repeatMap = {
    "day": "Day",
    "week": "Week",
    "month": "Month",
    "year": "Year",
  };

  late Map<int, CategoryModel> _currentCategoryList;

  late String _currentType;

  late int? _currentCategoryID;
  late String _currentCategoryName;
  late Icon _currentCategoryIcon;
  late Color _currentCategoryColor;

  late TransactionInputAccount _currentWalletFrom;
  late TransactionInputAccount _currentWalletTo;

  late bool _currentClear;
  late String _currentTransactionRepeatType;
  late String _currentCalendarType;
  late String _currentRepeatType;
  late int _currentRepeat;
  late int _currentTimes;
  late List<double> _amountList;
  late bool _fullAmount;

  late double _currentExchangeRate;
  late double _currentAmount;
  late double _conversionAmount;

  late List<LastTransactionModel> _filterList;
  late List<LastTransactionModel> _lastExpense;
  late List<LastTransactionModel> _lastIncome;
  late List<WalletModel> _walletList;
  late List<WalletModel> _walletListAll;
  late bool _isDisabled;
  
  final Map<String, List<WalletModel>> _walletMap = {};
  final Map<String, String> _accountMap = {};

  late bool _showCalendar;
  late bool _showDescription;

  late int _maxID;
  late Future<bool> _finishFetchAndSyncTransaction;

  @override
  void initState() {
    super.initState();

    // get ME
    _userMe = UserSharedPreferences.getUserMe();

    // check whether selected date is null or not?
    if (widget.selectedDate == null) {
      // if null then use current date
      _currentDate = _todayDate;
    }
    else {
      // if not set the current date as per selected date give by the parent
      // widget.
      _currentDate = (DateTime(widget.selectedDate!.year, widget.selectedDate!.month, widget.selectedDate!.day));
    }
    // once we got the date, convert the current date to local here
    _currentDate = _currentDate.toLocal();

    // get the default current amount
    _currentAmount = 0;
    _conversionAmount = 0;
    if (widget.currentTransaction != null) {
      _currentAmount = widget.currentTransaction!.amount;
      _conversionAmount = widget.currentTransaction!.amount * widget.currentTransaction!.exchangeRate;
    }

    // check the type by checkiung if we send current transaction or not?
    if (widget.currentTransaction == null) {
      // it means that this is add
      _currentType = "expense";
    }
    else {
      _currentType = widget.currentTransaction!.type;
    }

    // set clear as true
    _currentClear = true;

    // set repeat as single
    _currentTransactionRepeatType = 'single';

    // set calendar type as scroll
    _currentCalendarType = 'scroll';

    // default repeat type as month
    _currentRepeatType = 'month';

    // initialize the filter list and get the last expense and income
    // transaction to build the auto complete
    _filterList = [];
    _lastExpense = (TransactionSharedPreferences.getLastTransaction(type: "expense") ?? []);
    _lastIncome = (TransactionSharedPreferences.getLastTransaction(type: "income") ?? []);

    // get the list of enabled wallet
    _walletList = WalletSharedPreferences.getWallets(showDisabled: false);

    // generate wallet map
    _generateWalletMap();
    
    // get the list of disabled wallet if needed
    _walletListAll = WalletSharedPreferences.getWallets(showDisabled: true);

    // default the _isDisabled to false
    _isDisabled = false;

    // set the show calendar as false
    _showCalendar = false;
    _showDescription = false;
    
    // initialize all value needed for add and edit
    switch (widget.type) {
      case TransactionInputType.add:
        _initAdd();
        break;
      case TransactionInputType.edit:
        _initEdit();
        break;
    }

    // once all finished, get the current _maxID from Shared Preferences
    _maxID = TransactionSharedPreferences.getMaxID();

    // then try to get the latest max ID from server, if this is not the same
    // then sync the transaction first before we perform any action
    _finishFetchAndSyncTransaction = _fetchAndSyncTransaction();
  }

  @override
  void dispose() {
    _optionController.dispose();
    _autoCompleteController.dispose();

    // name fields
    _nameFocus.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    _exchangeController.dispose();
    _repeatController.dispose();
    _timesController.dispose();
    
    super.dispose();
  }

  void _initAdd() {
    if (widget.currentTransaction != null) {
      // put the current item name to the name controller
      _nameController.text = widget.currentTransaction!.name;

      // set the current date as today date
      _currentDate = _todayDate;

      // set for the correct category
      // check whether this is transfer or not first.
      if (_currentType == 'transfer') {
        // default the category icon and color as transfer
        _currentCategoryName = "";
        _currentCategoryColor = accentColors[4];
        _currentCategoryIcon = Icon(
          MyIonicons(MyIoniconsData.repeat).data,
          color: textColor,
        );
      }
      else {
        // get the actual category icon and color for this transaction
        _getCurrentCategoryIconAndColor(
          categoryId: widget.currentTransaction!.category!.id,
        );
      }
    }
    else {
      // get the current category and icon
      _getCurrentCategoryIconAndColor();
    }

    // set exchange rate as 1 (assuming that we will always send the same CCY)
    _currentExchangeRate = 1;
    _exchangeController.text = Globals.fCCY2.format(_currentExchangeRate);

    // default the repeat and times
    _repeatController.text = "1";
    _timesController.text = "3";
    _currentRepeat = 1;
    _currentTimes = 3;
    _amountList = [];
    _fullAmount = false;

    // set default user from and to
    _getUserFromWalletInfo(walletId: _userMe.defaultWallet);
    _getUserToWalletInfo(name: "To Wallet");
  }

  void _initEdit() {
    // put the current item name to the name controller
    _nameController.text = widget.currentTransaction!.name;
    
    // set the current wallet being used
    _getUserFromWalletInfo(walletId: widget.currentTransaction!.wallet.id);

    // set the selected date based on the current transaction date
    _currentDate = widget.currentTransaction!.date;

    // set the clear
    _currentClear = widget.currentTransaction!.cleared;

    // set the exchange rate
    _currentExchangeRate = widget.currentTransaction!.exchangeRate;
    _exchangeController.text = Globals.fCCY2.format(_currentExchangeRate);

    // set the description
    _descriptionController.text = widget.currentTransaction!.description;

    // check if this is transfer?
    // since for transfer we will have the To Wallet also
    if (_currentType == 'transfer') {
      // default the category icon and color as transfer
      _currentCategoryName = "";
      _currentCategoryColor = accentColors[4];
      _currentCategoryIcon = Icon(
        MyIonicons(MyIoniconsData.repeat).data,
        color: textColor,
      );

      // get the to wallet for transfer
      _getUserToWalletInfo(walletId: widget.currentTransaction!.walletTo!.id);
    }
    else {
      // get the actual category icon and color for this transaction
      _getCurrentCategoryIconAndColor(categoryId: widget.currentTransaction!.category!.id);
      
      // just initialize the to wallet
      _getUserToWalletInfo();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _finishFetchAndSyncTransaction,
      builder: (context, snapshot) {
        if (snapshot.hasData || snapshot.hasError) {
          String descriptionText = (_descriptionController.text.trim().isEmpty ? "Description" : _descriptionController.text);
          
          // limit the description text to 2 lines only
          if (descriptionText.split('\n').length > 2) {
            List<String> descList = descriptionText.split('\n');
            descriptionText = "${descList[0]}\n${descList[1]}…";
          }

          return Scaffold(
            appBar: AppBar(
              title: Center(child: Text(widget.title)),
              leading: IconButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: Icon(
                  MyIonicons(MyIoniconsData.close).data,
                ),
              ),
              actions: <Widget>[
                IconButton(
                  onPressed: () async {
                    // check if transaction being disabled due to one of the wallets
                    // are disabled.
                    if (!_isDisabled) {
                      // call parent save, all the handler on the async call should be
                      // coming from the parent instead here.
                      try {
                        List<TransactionModel> gen = [];

                        // default isOkay to false
                        bool isOkay = false;

                        gen = _generateTransaction();

                        // if all good then check the date whether this is future date
                        // or not?
                        if (_currentDate.isAfter(_todayDate.toLocal())) {
                          // show the dialog to ask user if they want to add future date
                          // transaction or else?
                          
                          late Future<bool?> result = ShowMyDialog(
                              dialogTitle: "Future Date",
                              dialogText: "Are you sure want to ${widget.type == TransactionInputType.add ? "add" : "update"} a future date?",
                              confirmText: "Add",
                              confirmColor: accentColors[0],
                              cancelText: "Cancel"
                          ).show(context);

                          await result.then((value) {
                            // check whether user press Add or Cancel
                            if(value == true) {
                              // user still want to add so add this transaction
                              isOkay = true;
                            }
                          });
                        }
                        else {
                          // same date, so just save the transaction
                          isOkay = true;
                        }

                        // check whether generated transaction have more than 1
                        // transaction or not?
                        if (
                          widget.type == TransactionInputType.add &&
                          gen.length > 1 &&
                          isOkay
                        ) {
                          // set isOkay to false again as we will ask user wheter
                          // they want to save all transaction or not?
                          isOkay = false;

                          DateTime firstDate = gen[0].date;
                          DateTime lastDate = gen[gen.length-1].date;

                          if (context.mounted) {                        
                            late Future<bool?> result = ShowMyDialog(
                                dialogTitle: "Repeat Transaction",
                                dialogText: "This will automatically add ${gen.length} transactions from ${Globals.dfddMMyyyy.formatLocal(firstDate)} until ${Globals.dfddMMyyyy.formatLocal(lastDate)}?",
                                confirmText: "Add",
                                confirmColor: accentColors[0],
                                cancelText: "Cancel"
                            ).show(context);

                            await result.then((value) {
                              // check whether user press Add or Cancel
                              if(value == true) {
                                // user still want to add so add this transaction
                                isOkay = true;
                              }
                            });
                          }
                        }

                        // check whether it's okay or not
                        if (isOkay) {
                          // save the transaction
                          widget.saveTransaction(gen);
                        }
                      }
                      catch(error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            createSnackBar(
                              message: error.toString().replaceAll('Exception: ', ''),
                            )
                          );
                        }
                      }
                    }
                  },
                  icon: Icon(
                    MyIonicons(MyIoniconsData.checkmark).data,
                    color: (_isDisabled ? primaryLight : Colors.white),
                  ),
                ),
                const SizedBox(width: 10,),
              ],
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 20),
                  color: secondaryDark,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: <Widget>[
                      Visibility(
                        visible: _isDisabled,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: primaryDark,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Center(
                            child: Text("Unable to edit wallet is disabled")
                          ),
                        ),
                      ),
                      const SizedBox(height: 10,),
                      Center(
                        child: SizedBox(
                          width: (100 * _txnTypeSlideItem.length).toDouble(),
                          child: TypeSlide<String>(
                            initialItem: _currentType,
                            editable: (widget.type == TransactionInputType.add ? true : false),
                            onValueChanged: ((selected) {
                              setState(() {
                                _currentType = selected.toLowerCase();
                          
                                // if type is transfer, change the name into "From Wallet"
                                // instead of wallet only
                                if (_currentType == 'transfer') {
                                  _getUserFromWalletInfo(
                                    walletId: _currentWalletFrom.id,
                                    name: "From Wallet"
                                  );
                                }
                                else {
                                  _getUserFromWalletInfo(
                                    walletId: _currentWalletFrom.id,
                                    name: "Wallet"
                                  );
                                }
                                _getCurrentCategoryIconAndColor();
                              });
                            }),
                            items: _txnTypeSlideItem,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20,),
                      _buildInput(),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _optionController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: <Widget>[
                        Visibility(
                          visible: (_currentType == 'transfer'),
                          child: _buildTransferWalletSelection()
                        ),
                        Visibility(
                          visible: (
                            _currentType == 'transfer' &&
                            (_currentWalletFrom.id > 0 && _currentWalletTo.id > 0) &&
                            (_currentWalletFrom.ccy != _currentWalletTo.ccy)
                          ),
                          child: Container(
                            height: 50,
                            decoration: const BoxDecoration(
                              border: Border(bottom: BorderSide(color: primaryLight, width: 1.0)),
                            ),
                            child: Row(
                              children: [
                                const SizedBox(width: 10,),
                                Icon(
                                  MyIonicons(MyIoniconsData.swap_horizontal_sharp).data,
                                  size: 20,
                                  color: textColor,
                                ),
                                const SizedBox(width: 10,),
                                Expanded(
                                  child: PointerInterceptor(
                                    child: TextFormField(
                                      controller: _exchangeController,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      cursorColor: primaryLight,
                                      decoration: const InputDecoration(
                                        hintText: "1.00",
                                        hintStyle: TextStyle(
                                          color: primaryLight,
                                        ),
                                        border: OutlineInputBorder(
                                          borderSide: BorderSide.none,
                                        ),
                                        contentPadding: EdgeInsets.zero,
                                        isCollapsed: true,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 15,
                                      ),
                                      inputFormatters: [
                                        LengthLimitingTextInputFormatter(12),
                                        DecimalTextInputFormatter(decimalRange: 11),
                                      ],
                                      onChanged: (value) {
                                        setState(() {
                                          _currentExchangeRate = (double.tryParse(value) ?? 1);
                                          _conversionAmount = _currentAmount * _currentExchangeRate;
                                        });
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10,),
                              ],
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            if (!_isDisabled) {
                              setState(() {
                                if (_showDescription) {
                                  _showDescription = !_showDescription;
                                }
                                _showCalendar = !_showCalendar;
                              });
                            }
                          },
                          child: Container(
                            height: 50,
                            padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
                            decoration: const BoxDecoration(
                              border: Border(bottom: BorderSide(color: primaryLight, width: 1.0)),
                            ),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  MyIonicons(MyIoniconsData.calendar_outline).data,
                                  size: 20,
                                  color: textColor,
                                ),
                                const SizedBox(width: 10,),
                                Expanded(
                                  child: Text(
                                    _calendarText()
                                  )
                                ),
                                SizedBox(
                                  width: 80,
                                  child: TypeSlide<String>(
                                    onValueChanged: ((value) {
                                      setState(() {                
                                        _currentCalendarType = value;
                                      });
                                    }),
                                    items: _txnCalendarType,
                                    initialItem: "scroll",
                                  ),
                                )
                              ],
                            ),
                          ),
                        ),
                        AnimationExpand(
                          expand: _showCalendar,
                          child: SizedBox(
                            height: 250,
                            child: GestureDetector(
                              onDoubleTap: () {
                                setState(() {
                                  _currentDate = _todayDate;
                                });
                              },
                              child: Container(
                                color: Colors.transparent,
                                child: _showCalendarWidget()
                              ),
                            ),
                          ),
                        ),
                        Visibility(
                          visible: (_currentType != 'transfer'),
                          child: _buildIncomeExpenseWalletSelection(),
                        ),
                        ..._repeatTransactionInput(),
                        Container(
                          height: 50,
                          padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
                          decoration: const BoxDecoration(
                            border: Border(bottom: BorderSide(color: primaryLight, width: 1.0)),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                MyIonicons(MyIoniconsData.checkbox_outline).data,
                                size: 20,
                                color: textColor,
                              ),
                              const SizedBox(width: 10,),
                              const Expanded(child: Text("Cleared")),
                              CupertinoSwitch(
                                value: _currentClear,
                                activeTrackColor: accentColors[0],
                                inactiveTrackColor: primaryLight,
                                onChanged: (_isDisabled ? null : (value) {
                                  setState(() {
                                    _currentClear = value;
                                  });
                                }),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            if (!_isDisabled) {
                              setState(() {
                                if(_showCalendar) {
                                  _showCalendar = false;
                                }
                                _showDescription = !_showDescription;
                              });
                            }
                          },
                          child: Container(
                            height: 50,
                            padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
                            decoration: const BoxDecoration(
                              border: Border(bottom: BorderSide(color: primaryLight, width: 1.0)),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  MyIonicons(MyIoniconsData.newspaper_outline).data,
                                  size: 20,
                                  color: textColor,
                                ),
                                const SizedBox(width: 10,),
                                Expanded(
                                  child: Text(
                                    descriptionText,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 2,
                                    softWrap: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        AnimationExpand(
                          expand: _showDescription,
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            child: PointerInterceptor(
                              child: TextFormField(
                                controller: _descriptionController,
                                cursorColor: textColor.withValues(alpha: 0.6),
                                keyboardType: TextInputType.multiline,
                                maxLines: 8,
                                maxLength: 250,
                                decoration: const InputDecoration(
                                  hintText: "Input description",
                                  hintStyle: TextStyle(
                                    color: primaryLight,
                                  ),
                                  enabledBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: textColor,
                                      width: 1.0,
                                    ),
                                  ),
                                  focusedBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: textColor,
                                      width: 1.0,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                        ),
                      ],
                    ),
                  ),
                ),
                _buildBottomBar(),
              ],
            ),
          );
        }
        else {
          return CommonLoadingPage(
            isNeedScaffold: true,
            loadingText: "Check and sync transaction",
          );
        }
      },
    );
  }

  Widget _showCalendarWidget() {
    if (_currentCalendarType == 'scroll') {
      return ScrollDatePicker(
        initialDate: _currentDate.toLocal(),
        minDate: DateTime(2010, 1, 1),
        barColor: accentColors[0],
        selectedColor: primaryDark,
        onDateChange: ((val) {
          setState(() {
            _currentDate = val.toLocal();
          });
        }),
      );
    }
    else {
      return CalendarDatePicker2(
        config: CalendarDatePicker2Config(
          calendarType: CalendarDatePicker2Type.single,
          selectedDayHighlightColor: accentColors[0],
          weekdayLabelTextStyle: const TextStyle(
            color: secondaryLight,
            fontSize: 15,
          ),
          dayTextStyle: const TextStyle(
            color: textColor,
            fontSize: 15,
          ),
          controlsTextStyle: const TextStyle(
            color: textColor,
            fontSize: 15,
          ),
          centerAlignModePicker: true,
        ),
        value: [_currentDate.toLocal()],
        onValueChanged: (value) {
          setState(() {
            _currentDate = value[0].toLocal();
          });
        },
      );
    }
  }

  Widget _buildInput() {
    if (_currentType == 'transfer') {
      return _buildInputTransfer();
    }
    else {
      return _buildInputExpenseIncome();
    }
  }

  Widget _buildInputTransfer() {
    bool isShowConversionAmount = false;

    // check if we have transfer to account
    if (
      (_currentWalletFrom.id > 0 && _currentWalletTo.id > 0) &&
      (_currentWalletFrom.ccy != _currentWalletTo.ccy)
    ) {
      isShowConversionAmount = true;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(50),
            color: _currentCategoryColor,
          ),
          child: _currentCategoryIcon,
        ),
        const SizedBox(width: 10,),
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: <Widget>[
              const Text(
                "Transfer",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5,),
            ],
          ),
        ),
        const SizedBox(width: 5,),
        Expanded(
          flex: 4,
          child: GestureDetector(
            onTap: (() async {
              if (!_isDisabled) {
                await _showCalculator();
      
                // check if both the current exchange rate and current amount
                // is not zero
                if (_currentAmount > 0 && _currentExchangeRate > 0) {
                  // calculate the conversion amount
                  setState(() {
                    _conversionAmount = _currentAmount * _currentExchangeRate;
                  });
                }
              }
            }),
            onDoubleTap: () async {
              if (!_isDisabled) {
                if (_currentAmount > 0) {
                  await _showCalculator(currentAmount: false);
        
                  // check if both the current exchange rate and current amount
                  // is not zero
                  if (_currentAmount > 0 && _conversionAmount > 0) {
                    // calculate the conversion amount
                    setState(() {
                      _currentExchangeRate = _conversionAmount / _currentAmount;
                      _exchangeController.text = Globals.fCCY2.format(_currentExchangeRate);
                    });
                  }
                }
              }
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                AutoSizeText(
                  (isShowConversionAmount ? "${_currentWalletFrom.ccy.toUpperCase()} ${Globals.fCCY.format(_currentAmount)}" : Globals.fCCY.format(_currentAmount)),
                  style: const TextStyle(
                    fontSize: 25,
                    color: textColor,
                  ),
                  textAlign: TextAlign.end,
                  maxLines: 1,
                ),
                (isShowConversionAmount ? AutoSizeText(
                  (isShowConversionAmount ? "${_currentWalletTo.ccy.toUpperCase()} ${Globals.fCCY.format(_conversionAmount)}" : Globals.fCCY.format(_conversionAmount)),
                  style: const TextStyle(
                    fontSize: 18,
                    color: secondaryLight,
                  ),
                  textAlign: TextAlign.end,
                  maxLines: 1,
                ) : const SizedBox.shrink()),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInputExpenseIncome() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.start,
      children: <Widget>[
        GestureDetector(
          onTap: () {
            if (!_isDisabled) {
              // show the modal bottom sheet
              showModalBottomSheet(
                context: context,
                builder: (BuildContext context) {
                  String title = "";
                  if (_currentType == 'income') {
                    title = "Income Category";
                  }
                  else {
                    title = "Expense Category";
                  }

                  return MyBottomSheet(
                    context: context,
                    title: title,
                    screenRatio: 0.75,
                    child:  GridView.count(
                      crossAxisCount: 4,
                      children: _generateIconCategory(),
                    ),
                  );
                }
              );
            }
          },
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(50),
              color: _currentCategoryColor,
            ),
            child: _currentCategoryIcon,
          ),
        ),
        const SizedBox(width: 10,),
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: <Widget>[
              PointerInterceptor(
                child: TextFormField(
                  controller: _nameController,
                  focusNode: _nameFocus,
                  enabled: (!_isDisabled),
                  enableSuggestions: false,
                  cursorColor: textColor.withValues(alpha: 0.6),
                  keyboardType: TextInputType.name,
                  decoration: const InputDecoration(
                    hintText: "Item name",
                    hintStyle: TextStyle(
                      color: primaryLight,
                    ),
                    border: OutlineInputBorder(
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: EdgeInsets.zero,
                    isCollapsed: true,
                  ),
                  onChanged: ((lookup) {
                    // generate the auto complete
                    _filterAutoComplete(lookup);
                  }),
                  onTap: (() {
                    _filterAutoComplete(_nameController.text);
                  }),
                  onFieldSubmitted: ((value) async {
                    // ensure that the value got some length, before we focus
                    // on the amount controller
                    if(value.trim().isNotEmpty) {
                      // check whether we already have amount or not?
                      // if already have amount, then we don't need to show the
                      // calculator again, as it might be user input the amount
                      // first, then put the name later.
                      if (_currentAmount <= 0) {
                        // show the calculator
                        await _showCalculator();
                      }
                      else {
                        // check if name has focus or not?
                        if (_nameFocus.hasFocus) {
                          // unfocus from name text field
                          _nameFocus.unfocus();
                        }
                      }
                    }
                  }),
                  textInputAction: TextInputAction.done,
                ),
              ),
              const SizedBox(height: 5,),
              Container(
                padding: const EdgeInsets.fromLTRB(5, 0, 0, 0),
                child: Text(_currentCategoryName),
              ),
            ],
          ),
        ),
        const SizedBox(width: 5,),
        Expanded(
          flex: 4,
          child: GestureDetector(
            onTap: (() async {
              if (!_isDisabled) {
                await _showCalculator();
              }
            }),
            child: AutoSizeText(
              Globals.fCCY.format(_currentAmount),
              style: const TextStyle(
                fontSize: 25,
                color: textColor,
              ),
              textAlign: TextAlign.end,
              maxLines: 1,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showCalculator({bool currentAmount = true}) async {
    // check if name has focus or not?
    if (_nameFocus.hasFocus) {
      // unfocus from name text field
      _nameFocus.unfocus();
    }

    // navigate to the transaction calculator, as showing the calculator in
    // bottom sheet causing a lot of issue due to safe area in phone.
    // iOS is shit, and yes, it still shit for PWA application.

    // first create the TransactionCalculatorArgs
    TransactionCalculatorArgs args = TransactionCalculatorArgs(
      isCurrentAmount: currentAmount,
      currentAmount: _currentAmount,
      conversionAmount: _conversionAmount,
      currentType: _currentType,
    );
    
    // call the transaction calculator page
    await Navigator.pushNamed<TransactionCalculatorArgs>(
      context,
      '/transaction/calculator',
      arguments: args,
    ).then((result) async {
      if (result != null) {
        setState(() {
          if (currentAmount) {
            // set the current amount as previous current amount if value is null
            _currentAmount = result.currentAmount;
          }
          else {
            // it means that this is for the conversion amount
            _conversionAmount = result.conversionAmount;
          }

          // generate the list amount
          _generateListAmount();
        });

        // check if we got double tap or not?
        if (result.isDoubleTap ?? false) {
          // check whether this is expense/income/transfer
          if (_currentType == 'transfer') {
            // show the to account selection for transfer
            await _showAccountSelection(
              title: "From Account",
              selectedId: _currentWalletFrom.id,
              disableID: _currentWalletTo.id,
              onTap: ((wallet) async {
                // set the current wallet from and showed the account
                // selection for the to account directly
                setState(() {
                  _currentWalletFrom = TransactionInputAccount(
                    id: wallet.id,
                    name: wallet.name,
                    type: wallet.walletType.type.toLowerCase(),
                    ccType: wallet.creditCardType.type.toLowerCase(),
                    ccy: wallet.currency.name.toLowerCase(),
                  );
                });

                // show the to account selection
                await _showAccountSelection(
                  title: "To Account",
                  selectedId: _currentWalletTo.id,
                  disableID: _currentWalletFrom.id,
                  onTap: ((wallet) {
                    setState(() {
                      _currentWalletTo = TransactionInputAccount(
                        id: wallet.id,
                        name: wallet.name,
                        type: wallet.walletType.type.toLowerCase(),
                        ccType: wallet.creditCardType.type.toLowerCase(),
                        ccy: wallet.currency.name.toLowerCase(),
                      );
                    });
                  })
                );
              }),
            );
          }
          else {
            // show the to account selection for expense/income
            await _showAccountSelection(
              title: "From Account",
              selectedId: _currentWalletFrom.id,
              onTap: ((wallet) {
                setState(() {
                  _currentWalletFrom = TransactionInputAccount(
                    id: wallet.id,
                    name: wallet.name,
                    type: wallet.walletType.type.toLowerCase(),
                    ccType: wallet.creditCardType.type.toLowerCase(),
                    ccy: wallet.currency.name.toLowerCase(),
                  );
                });
              })
            );
          }
        }
      }
    });
  }

  Future<void> _showAccountSelection({
    required String title,
    required int selectedId,
    int disableID = -1,
    required Function(WalletModel) onTap,
  }) async {
    // IconData disableIcon;
    // Color? disableColor;
    // bool isDisabled = false;
    
    return showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return AccountSelector(
          title: title,
          accountMap: _accountMap,
          walletMap: _walletMap,
          selectedID: selectedId,
          onTap: onTap,
          disableID: disableID,
          screenRatio: 0.50,
        );
      }
    );
  }

  Widget _buildIncomeExpenseWalletSelection() {
    return GestureDetector(
      onTap: () async {
        if (!_isDisabled) {
          await _showAccountSelection(
            title: "Account",
            selectedId: _currentWalletFrom.id,
            onTap: ((wallet) {
              setState(() {
                _currentWalletFrom = TransactionInputAccount(
                  id: wallet.id,
                  name: wallet.name,
                  type: wallet.walletType.type.toLowerCase(),
                  ccType: wallet.creditCardType.type.toLowerCase(),
                  ccy: wallet.currency.name.toLowerCase(),
                );
              });
            })
          );
        }
      },
      child: Container(
        height: 50,
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: primaryLight, width: 1.0)),
        ),
        child: Row(
          children: [
            Icon(
              MyIonicons(MyIoniconsData.wallet_outline).data,
              size: 20,
              color: textColor,
            ),
            const SizedBox(width: 10,),
            Text(_currentWalletFrom.name),
          ],
        ),
      ),
    );
  }

  Widget _buildTransferWalletSelection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 20),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: primaryLight, width: 1.0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const SizedBox(width: 30,),
          Expanded(
            child: GestureDetector(
              onTap: () async {
                if (!_isDisabled) {
                  await _showAccountSelection(
                    title: "From Account",
                    selectedId: _currentWalletFrom.id,
                    disableID: _currentWalletTo.id,
                    onTap: ((wallet) async {
                      // set the current wallet from and showed the account
                      // selection for the to account directly
                      setState(() {
                        _currentWalletFrom = TransactionInputAccount(
                          id: wallet.id,
                          name: wallet.name,
                          type: wallet.walletType.type.toLowerCase(),
                          ccType: wallet.creditCardType.type.toLowerCase(),
                          ccy: wallet.currency.name.toLowerCase(),
                        );
                      });

                      // check if we already have to account selected or not?
                      // if not, then we can show the to account selection directly
                      if (_currentWalletTo.id <= 0) {
                        // show the to account selection
                        await _showAccountSelection(
                          title: "To Account",
                          selectedId: _currentWalletTo.id,
                          disableID: _currentWalletFrom.id,
                          onTap: ((wallet) {
                            setState(() {
                              _currentWalletTo = TransactionInputAccount(
                                id: wallet.id,
                                name: wallet.name,
                                type: wallet.walletType.type.toLowerCase(),
                                ccType: wallet.creditCardType.type.toLowerCase(),
                                ccy: wallet.currency.name.toLowerCase(),
                              );
                            });
                          })
                        );
                      }
                    }),
                  );
                }
              },
              child: Container(
                color: Colors.transparent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Container(
                      height: 40,
                      width: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(40),
                        color: (_currentWalletFrom.type.isNotEmpty ? IconList.getColor(_currentWalletFrom.type) : accentColors[4]),
                      ),
                      child: _getTransferOutIcon(_currentWalletFrom.type, ccType: _currentWalletFrom.ccType),
                    ),
                    const SizedBox(height: 5,),
                    Text((_currentWalletFrom.name.isNotEmpty ? _currentWalletFrom.name : "From Account")),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10,),
          GestureDetector(
            onDoubleTap: (() {
              // swap from and to account
              if (_currentWalletFrom.id > 0 && _currentWalletTo.id > 0) {
                setState(() {
                  TransactionInputAccount temp = _currentWalletFrom;
                  _currentWalletFrom = _currentWalletTo;
                  _currentWalletTo = temp;
                });
              }
            }),
            child: SizedBox(
              height: 40,
              child: Icon(
                MyIonicons(MyIoniconsData.git_compare_sharp).data,
                size: 40,
                color: primaryLight,
              ),
            ),
          ),
          const SizedBox(width: 10,),
          Expanded(
            child: GestureDetector(
              onTap: () async {
                if (!_isDisabled) {
                  await _showAccountSelection(
                    title: "To Account",
                    selectedId: _currentWalletTo.id,
                    disableID: _currentWalletFrom.id,
                    onTap: ((wallet) {
                      setState(() {
                        _currentWalletTo = TransactionInputAccount(
                          id: wallet.id,
                          name: wallet.name,
                          type: wallet.walletType.type.toLowerCase(),
                          ccType: wallet.creditCardType.type.toLowerCase(),
                          ccy: wallet.currency.name.toLowerCase(),
                        );
                      });
                    })
                  );
                }
              },
              child: Container(
                color: Colors.transparent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Container(
                      height: 40,
                      width: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(40),
                        color: (_currentWalletTo.type.isNotEmpty ? IconList.getColor(_currentWalletTo.type) : Colors.grey[600]),
                      ),
                      child: _getTransferInIcon(_currentWalletTo.type, ccType: _currentWalletTo.ccType),
                    ),
                    const SizedBox(height: 5,),
                    Text((_currentWalletTo.name.isNotEmpty ? _currentWalletTo.name : "To Account")),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 30,),
        ],
      ),
    );
  }

  Widget _getTransferInIcon(String name, {String? ccType}) {
    if(name.isNotEmpty) {
      return IconList.getIcon(name.toLowerCase(), ccType: (ccType ?? "").toLowerCase());
    }
    else {
      return Icon(
        MyIonicons(MyIoniconsData.download).data,
        size: 20,
        color: textColor,
      );
    }
  }

  Widget _getTransferOutIcon(String name, {String? ccType}) {
    if(name.isNotEmpty) {
      return IconList.getIcon(name.toLowerCase(), ccType: (ccType ?? "").toLowerCase());
    }
    else {
      return Icon(
        MyIonicons(MyIoniconsData.push).data,
        size: 20,
        color: textColor,
      );
    }
  }

  Widget _buildBottomBar() {
    if (_nameFocus.hasFocus) {
      return _buildAutoComplete();
    }
    else {
      return const SizedBox.shrink();
    }
  }

  Widget _buildAutoComplete() {
    // if we don't have filter list then just return sized box shrink.
    if (_filterList.isEmpty) {
      return const SizedBox.shrink();
    }

    // other than that we can generate the auto complete
    return Container(
      height: 35,
      padding: const EdgeInsets.fromLTRB(0, 5, 0, 5),
      width: MediaQuery.of(context).size.width,
      color: secondaryDark,
      child: TextFieldTapRegion(
        child: ListView.builder(
          controller: _autoCompleteController,
          itemCount: (_filterList.length > 50 ? 50 : _filterList.length),
          scrollDirection: Axis.horizontal,
          itemBuilder: ((context, index) {
            return GestureDetector(
              onTap: (() async {
                // set automatically the name controller text, and the category
                // based on the auto complete selection
                setState(() {
                  _nameController.text = _filterList[index].name;
                  _getCurrentCategoryIconAndColor(categoryId: _filterList[index].category.id);
                });

                // check if we already have amount or not?
                // if already have amount, then no need to showed the calculator
                // as user might be already put the amount before input name
                if (_currentAmount <= 0) {
                  // show the calculator
                  await _showCalculator();
                }
                else {
                  // check if name has focus or not?
                  if (_nameFocus.hasFocus) {
                    // unfocus from name text field
                    _nameFocus.unfocus();
                  }
                }
              }),
              child: Container(
                margin: const EdgeInsets.fromLTRB(10, 0, 0, 0),
                padding: const EdgeInsets.fromLTRB(2, 2, 10, 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(35),
                  color: IconColorList.getColor(_filterList[index].category.name, _currentType),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: IconColorList.getIcon(
                        _filterList[index].category.name,
                        _currentType,
                        14,
                        IconColorList.getColor(_filterList[index].category.name, _currentType),
                      ),
                    ),
                    const SizedBox(width: 5,),
                    Center(child: Text(_filterList[index].name)),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  List<Widget> _generateIconCategory() {
    List<Widget> ret = [];

    // loop thru all the _currentCategoryList, and generate the category icon
    _currentCategoryList.forEach((key, value) {
      ret.add(_iconCategory(value));
    });

    return ret;
  }

  Widget _iconCategory(CategoryModel category) {
    // check if this is expense or income
    Color iconColor;
    Icon icon;

    if(category.type.toLowerCase() == "expense") {
      iconColor = IconColorList.getExpenseColor(category.name.toLowerCase());
      icon = IconColorList.getExpenseIcon(category.name.toLowerCase());
    } else {
      iconColor = IconColorList.getIncomeColor(category.name.toLowerCase());
      icon = IconColorList.getIncomeIcon(category.name.toLowerCase());
    }

    return GestureDetector(
      onTap: () {
        setState(() {
          _currentCategoryID = category.id;
          _currentCategoryName = category.name;
          _currentCategoryColor = iconColor;
          _currentCategoryIcon = icon;
        });
        Navigator.pop(context);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Center(
            child: Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(50),
                color: iconColor,
              ),
              child: icon,
            ),
          ),
          Center(
            child: Text(
              category.name,
              style: const TextStyle(
                fontSize: 10,
                color: textColor,
              ),
              softWrap: true,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _repeatTransactionInput() {
    // if this is edit then no need to show this
    if (widget.type != TransactionInputType.add || _currentType == 'transfer') {
      return const [SizedBox.shrink()];
    }

    List<Widget> ret = [];
    ret.add(
        Container(
        height: 50,
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: primaryLight, width: 1.0)),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              MyIonicons(MyIoniconsData.repeat).data,
              size: 20,
              color: textColor,
            ),
            const SizedBox(width: 10,),
            Expanded(child: Text("${_currentTransactionRepeatType.substring(0,1).toUpperCase()}${_currentTransactionRepeatType.substring(1).toLowerCase()}")),
            const SizedBox(width: 10,),
            SizedBox(
              width: 80,
              child: TypeSlide<String>(
                onValueChanged: ((value) {
                  setState(() {                
                    _currentTransactionRepeatType = value;
                  });
                }),
                items: _txnSingleRepeatItem,
                initialItem: "single",
                editable: (widget.type == TransactionInputType.add ? true : false),
              ),
            )
          ],
        ),
      ),
    );

    ret.add(
      AnimationExpand(
        expand: _currentTransactionRepeatType == 'repeat',
        child: Container(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.start,
                children: <Widget>[
                  Text("Every"),
                  const SizedBox(width: 10,),
                  Container(
                    width: 50,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: secondaryBackground,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: PointerInterceptor(
                      child: TextFormField(
                        controller: _repeatController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: false),
                        cursorColor: primaryLight,
                        decoration: const InputDecoration(
                          hintText: "2",
                          hintStyle: TextStyle(
                            color: primaryLight,
                          ),
                          border: OutlineInputBorder(
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: EdgeInsets.zero,
                          isCollapsed: true,
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                        ),
                        textAlign: TextAlign.center,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(3),
                        ],
                        onChanged: ((value) {
                          setState(() {                      
                            // convert the current times
                            _currentRepeat = (int.tryParse(value) ?? 0);
                            _generateListAmount();
                          });
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10,),
                  MySelector(
                    data: _repeatMap,
                    initialKeys: "month",
                    onChange: ((key) {
                      setState(() {                        
                        _currentRepeatType = key;
                        _generateListAmount();
                      });
                    }),
                  ),
                  const SizedBox(width: 10,),
                  Container(
                    width: 50,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: secondaryBackground,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: PointerInterceptor(
                      child: TextFormField(
                        controller: _timesController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: false),
                        cursorColor: primaryLight,
                        decoration: const InputDecoration(
                          hintText: "1",
                          hintStyle: TextStyle(
                            color: primaryLight,
                          ),
                          border: OutlineInputBorder(
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: EdgeInsets.zero,
                          isCollapsed: true,
                        ),
                        style: const TextStyle(
                          fontSize: 15,
                        ),
                        textAlign: TextAlign.center,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(3),
                        ],
                        onChanged: ((value) {
                          setState(() {                      
                            // convert the current times
                            _currentTimes = (int.tryParse(value) ?? 0);
                            _generateListAmount();
                          });
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10,),
                  Text("times"),
                ],
              ),
              const SizedBox(height: 5,),
              Row(
                children: [
                  const Expanded(child: Text("Same amount transaction")),
                  CupertinoSwitch(
                    value: _fullAmount,
                    activeTrackColor: accentColors[0],
                    inactiveTrackColor: primaryLight,
                    onChanged: (_isDisabled ? null : (value) {
                      setState(() {
                        _fullAmount = value;
                        _generateListAmount();
                      });
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 5,),
              _paymentList(),
            ],
          )
        ),
      )
    );

    return ret;
  }

  Widget _paymentList() {
    if (_amountList.isEmpty) {
      return const SizedBox.shrink();
    }

    DateTime date = _currentDate;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: secondaryLight,
          width: 1.0,
          style: BorderStyle.solid,
        )
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: List<Widget>.generate(_amountList.length, (index) {
          Border border;
          if (index < (_amountList.length - 1)) {
            border = Border(
              bottom: BorderSide(
                color: secondaryLight,
                width: 1.0,
                style: BorderStyle.solid,
              )
            );
          }
          else {
            border = Border();
          }

          switch(_currentRepeatType) {
            case "day":
              date = _currentDate.add(Duration(days: (_currentRepeat * index)));
              break;
            case "week":
              date = _currentDate.add(Duration(days: ((_currentRepeat * index) * 7)));
              break;
            case "month":
              date = DateTime(
                _currentDate.year,
                _currentDate.month + index,
                _currentDate.day
              );
              break;
            case "year":
              date = DateTime(
                _currentDate.year + index,
                _currentDate.month,
                _currentDate.day
              );
              break;
          }

          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              border: border,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  flex: 1,
                  child: Center(child: Text("${index + 1}")),
                ),
                Expanded(
                  flex: 2,
                  child: Text(Globals.dfddMMMyyyy.formatLocal(date)),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    _amountList[index].formatCurrency(shorten: false, decimalNum: 2),
                    textAlign: TextAlign.right,
                  ),
                ),
                const SizedBox(width: 10,),
                GestureDetector(
                  onTap: (() {
                    if (index > 0) {
                      _swapAmountList(index - 1, index);
                    }
                  }),
                  child: Container(
                    width: 20,
                    height: 20,
                    color: Colors.transparent,
                    child: Center(
                      child: Icon(
                        MyIonicons(MyIoniconsData.caret_up).data,
                        size: 15,
                        color: secondaryLight,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 5,),
                GestureDetector(
                  onTap: (() {
                    if (index < (_amountList.length - 1)) {
                      _swapAmountList(index, index + 1);
                    }
                  }),
                  child: Container(
                    width: 20,
                    height: 20,
                    color: Colors.transparent,
                    child: Center(
                      child: Icon(
                        MyIonicons(MyIoniconsData.caret_down).data,
                        size: 15,
                        color: secondaryLight,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },),
      ),
    );
  }

  void _swapAmountList(int a, int b) {
    if (_amountList.isNotEmpty) {
      if (_amountList.length >= a && (b < _amountList.length)) {
        setState(() {
          double tmp = _amountList[a];
          _amountList[a] = _amountList[b];
          _amountList[b] = tmp;
          
        });
      }
    }
  }

  void _generateListAmount() {
    // only do for transaction add
    if (widget.type == TransactionInputType.add) {
      // ensure times more than 0
      if (
          _currentAmount > 0 &&
          _currentTimes > 1 &&
          _currentRepeat > 0
        ) {
        // clear the list amount
        _amountList.clear();

        // check if the full amount is true or not?
        if (_fullAmount) {
          _amountList = List<double>.generate(_currentTimes, (index) {
            return _currentAmount;
          },);
        }
        else {
          // get the calculated amount
          double paymentAmount = _currentAmount / _currentTimes;

          // now format the amount to double digit only
          String paymentAmountString = paymentAmount.toStringAsFixed(2);
          // convertt back from string to double
          try {
            paymentAmount = double.parse(paymentAmountString);

            // generate the list amount
            _amountList = List<double>.generate(_currentTimes, (index) {
              return paymentAmount;
            },);

            // now calculate if the total payment amount equal with the total amount
            // we need to put
            double totalPaymentAmount = paymentAmount * _currentTimes;

            double addSubPayment = 0.01;
            if (totalPaymentAmount > _currentAmount) {
              addSubPayment = -0.01;
            }

            int i = 0;
            while(_currentAmount != totalPaymentAmount && i < _amountList.length) {
              // check if i is odd
              if ((i % 2 == 1)) {
                _amountList[i] = paymentAmount + addSubPayment;
              }

              // check current totalPaymentAmount
              totalPaymentAmount = 0;
              for (double amount in _amountList) {
                totalPaymentAmount = totalPaymentAmount + amount;
              }

              // next i
              i = i + 1;
            }
          }
          catch(e) {
            throw Exception("Error when convert the payment amount");
          }
        }
      }
    }
  }

  void _filterAutoComplete(String lookup) {
    List<LastTransactionModel> filter = [];

    // clear the last found
    _filterList.clear();

    // check what is the current type so we know which data we need to look for
    if(_currentType == "expense") {
      // look at expense
      for (LastTransactionModel element in _lastExpense) {
        if(element.name.toLowerCase().contains(lookup.toLowerCase())) {
          // add this element to _lastFound
          filter.add(element);
        }
      }
    }
    else {
      for (LastTransactionModel element in _lastIncome) {
        if(element.name.toLowerCase().contains(lookup.toLowerCase())) {
          // add this element to _lastFound
          filter.add(element);
        }
      }
    }

    setState(() {
      _filterList = filter;
    });
  }

  void _getCurrentCategoryIconAndColor({int? categoryId}) {
    if (_currentType == 'transfer') {
      _currentCategoryName = "";
      _currentCategoryColor = accentColors[4];
      _currentCategoryIcon = Icon(
        MyIonicons(MyIoniconsData.repeat).data,
        color: textColor,
      );
    }
    else {
      // get current category list based on current type
      _currentCategoryList = CategorySharedPreferences.getCategory(type: _currentType);

      // check if we got category id or not?
      if (categoryId != null) {
        _currentCategoryID  = categoryId;
      }
      else {
        // select whether this is income or expense
        if (_currentType == "expense") {
          _currentCategoryID = _userMe.defaultCategoryExpense;
        }
        else {
          _currentCategoryID = _userMe.defaultCategoryIncome;
        }
      }

      // check if we have default category or not?
      if ((_currentCategoryID ?? 0) > 0) {
        _currentCategoryName = _currentCategoryList[_currentCategoryID]!.name;
        _currentCategoryColor = IconColorList.getColor(
                                  _currentCategoryName,
                                  _currentType
                                );
        _currentCategoryIcon = IconColorList.getIcon(
                                  _currentCategoryName,
                                  _currentType
                                );
      }
      else {
        _currentCategoryName = "Select Category";
        _currentCategoryColor = textColor2;
        _currentCategoryIcon = Icon(
          MyIonicons(MyIoniconsData.file_tray_full).data,
          color: Colors.black,
        );
      }
    }
  }

  String _calendarText() {
    if(_currentDate.isSameDate(date: DateTime.now())) {
      return "Today";
    }
    else {
      // format selected date with Day, dd MMM yyyy
      return Globals.dfeMMMMddyyyy.formatLocal(_currentDate);
    }
  }

  void _getUserFromWalletInfo({int? walletId, String? name}) {
    // default the value of wallet information
    _currentWalletFrom = TransactionInputAccount(
      id: -1,
      name: (name ?? "Wallet"),
      type: "",
      ccType: "other",
      ccy: "",
    );

    // check if wallet ID more than 0, if so then we can default the wallet
    // with the one user selected.
    if ((walletId ?? 0) > 0) {
      // loop thru wallet list and set the correct info to the wallet
      for(int i = 0; i < _walletListAll.length; i++) {
        // check if the wallet id is the same as the one being sent?
        if (walletId! == _walletListAll[i].id) {
          _currentWalletFrom = TransactionInputAccount(
            id: walletId,
            name: _walletListAll[i].name,
            type: _walletListAll[i].walletType.type.toLowerCase(),
            ccType: _walletListAll[i].creditCardType.type.toLowerCase(),
            ccy: _walletListAll[i].currency.name.toLowerCase(),
          );

          // check whether this wallet is enabled or not?
          if (!_walletListAll[i].enabled) {
            _isDisabled = true;
          }
        }
      }
    }
  }

  void _getUserToWalletInfo({int? walletId, String? name}) {
    // check whether wallet ID is being set or not? and if being set ensure
    // the ID is > 0.
    if ((walletId ?? 0) <= 0) {
      // just put default value for the wallet selection.
      _currentWalletTo = TransactionInputAccount(
        id: -1,
        name: (name ?? "Wallet"),
        type: "",
        ccType: "other",
        ccy: "",
      );
    }
    else {
      // loop thru wallet list and set the correct info to the wallet
      for(int i = 0; i < _walletListAll.length; i++) {
        // check if the wallet id is the same as the one being sent?
        if (walletId! == _walletListAll[i].id) {
          _currentWalletTo = TransactionInputAccount(
            id: walletId,
            name: _walletListAll[i].name,
            type: _walletListAll[i].walletType.type.toLowerCase(),
            ccType: _walletListAll[i].creditCardType.type.toLowerCase(),
            ccy: _walletListAll[i].currency.name.toLowerCase(),
          );

          // check whether this wallet is enabled or not?
          if (!_walletListAll[i].enabled) {
            _isDisabled = true;
          }
        }
      }
    }
  }

  void _generateWalletMap() {
    // clear wallet map and account map
    _walletMap.clear();
    _accountMap.clear();

    // add the default All in the account map
    _accountMap['all'] = 'All';

    // create list for default all tab
    _walletMap['all'] = [];

    // loop thru wallet list to get the wallet type, and add it to the wallet map
    String walletKey;
    for(int i=0; i<_walletList.length; i++) {
      // get current wallet key
      walletKey = _walletList[i].walletType.type;

      // check if this key already exists in wallet map or not?
      if (!_walletMap.containsKey(walletKey)) {
        // create the new list for this key
        _walletMap[walletKey] = [];
        _accountMap[walletKey] = walletKey;
      }

      // add this wallet to the wallet map
      _walletMap['all']!.add(_walletList[i]);
      _walletMap[walletKey]!.add(_walletList[i]);
    }
  }

  List<TransactionModel> _generateTransaction() {
    List<TransactionModel> ret = [];
    
    double? currentAmount;
    WalletCategoryTransactionModel? category;
    WalletCategoryTransactionModel walletFrom;
    WalletCategoryTransactionModel? walletTo;
    WalletCategoryTransactionModel usersPermissionsUser = WalletCategoryTransactionModel(_userMe.id);
    DateTime txnDate = _currentDate.toLocal();
    String description = _descriptionController.text.trim();

    // if this is expense or income, check for name and category
    if (_currentType == 'expense' || _currentType == 'income') {
      if (_nameController.text.trim().isEmpty) {
        throw Exception('Name is mandatory for $_currentType');
      }
      else {
        // ensure the name length is >= 2
        if (_nameController.text.trim().length < 2) {
          throw Exception('Minimum length for name are 2');
        }
      }

      // check category
      if ((_currentCategoryID ?? 0) < 0) {
        throw Exception('Please select $_currentType category');
      }
      else {
        category = WalletCategoryTransactionModel(_currentCategoryID!);
      }

      // check whether this is repeat transaction or not?
      if (_currentTransactionRepeatType == 'repeat') {
        if (_currentTimes <= 1) {
          throw Exception('Repeat times should be more than 1');
        }

        if (_currentRepeat <= 0) {
          throw Exception('Repeat value should be more than 0');
        }
      }
    }

    // check if the amount is not empty
    if (_currentAmount <= 0) {
      throw Exception('Amount should be more than 0');
    }
    else {
      // we got the amount, clamp the result to 2 digit
      currentAmount = num.parse(_currentAmount.toStringAsFixed(2)).toDouble();
    }

    // check if wallet already selected or not?
    if (_currentWalletFrom.id <= 0) {
      // wallet not yet selected
      throw Exception('Select wallet');
    }
    else {
      walletFrom = WalletCategoryTransactionModel(_currentWalletFrom.id);
    }

    // if this is transfer then the to wallet should be selected also
    if (_currentType == 'transfer') {
      // check the to wallet id
      if (_currentWalletTo.id <= 0) {
        throw Exception('Select destination wallet');
      }
      else {
        // create the walletTo
        walletTo = WalletCategoryTransactionModel(_currentWalletTo.id);
      }

      // default the category as -1, since transfer doesn't have any category
      // it's just movement of money.
      category = WalletCategoryTransactionModel(-1);

      // default the _currentExchangeRate as 1
      _currentExchangeRate = 1;

      // check if wallet from and to have different currency ID
      if (_currentWalletFrom.ccy != _currentWalletTo.ccy) {
        // try to convert the exchange rate text fields
        try {
          _currentExchangeRate = double.parse(_exchangeController.text.trim());
        }
        catch (error) {
          throw Exception('Invalid exchange rate');          
        }

        // ensure exchange rate should be more than 0
        if (_currentExchangeRate <= 0) {
          // exchange rate should be more than 0
          throw Exception('Exchange rate should be more than 0');
        }
      }
    }

    // check if we have single transaction or multiple transaction?
    if (
        _currentTransactionRepeatType == 'repeat' &&
        _currentTimes > 1 &&
        _currentRepeat > 0 &&
        _currentType != 'transfer'
      ) {
      if (_currentTimes == _amountList.length) {
        // loop thru times
        for(int i=0; i<_currentTimes; i++) {
          // if times more than 1, add description automatically
          if (_currentTimes > 1) {
            description = '${_nameController.text.trim()} transaction ${i+1} of $_currentTimes\n${_descriptionController.text.trim()}';
          }

          // generate the transaction model
          ret.add(
            TransactionModel(
              _nameController.text.trim(),
              _currentType,
              category,
              txnDate,
              walletFrom,
              _currentClear,
              description,
              usersPermissionsUser,
              _amountList[i],
              walletTo,
              _currentExchangeRate
            )
          );

          // generate the next date
          switch(_currentRepeatType) {
            case "day":
              txnDate = txnDate.add(Duration(days: _currentRepeat)).toLocal();
              break;
            case "week":
              txnDate = txnDate.add(Duration(days: (_currentRepeat * 7))).toLocal();
              break;
            case "month":
              txnDate = DateTime(
                txnDate.year,
                txnDate.month + 1,
                txnDate.day
              ).toLocal();
              break;
            case "year":
              txnDate = DateTime(
                txnDate.year + 1,
                txnDate.month,
                txnDate.day
              ).toLocal();
              break;
          }
        }
      }
      else {
        throw Exception('Amount list is not yet generated');
      }
    }
    else {
      // generate the transaction model
      ret.add(
        TransactionModel(
          _nameController.text.trim(),
          _currentType,
          category,
          txnDate,
          walletFrom,
          _currentClear,
          description,
          usersPermissionsUser,
          currentAmount,
          walletTo,
          _currentExchangeRate
        )
      );
    }

    return ret;
  }

  Future<bool> _fetchAndSyncTransaction() async {
    bool continueSync = true;
    int currentMaxID = -1;

    // check if user enable the transaction sync or not?
    if (!_userMe.autoSyncTransaction) {
      // user not enable auto sync transaction, so we can just return true
      return true;
    }

    // ensure that max ID is more than 0
    if (_maxID <= 1) {
      Log.info(message: "No transaction yet in the server, no need to sync");
      return true;
    }

    // check if current max ID is the same as the one in the server
    await _transactionHTTP.fetchMaxID(id: _maxID).then((maxID) async {
      // check if current max ID is less than the one in the server
      if (_maxID < maxID.id) {
        currentMaxID = maxID.id;
        Log.info(message: "⏳ Data unsyc (Local MaxID $_maxID, Remote MaxID ${maxID.id}), sync data");
      }
      else {
        // seems like the transaction is deleted, as this max ID is coming from
        // server we should make this max ID as the truth source and use it
        // for current max ID
        TransactionSharedPreferences.setMaxID(id: maxID.id);
        continueSync = false;
      }
    });

    // check if we need to continue sync or not?
    if (continueSync) {
      await _transactionHTTP.fetchUnsyncDate(id: _maxID).then((dateList) async {
        // check if we have this transaction in our shared preferences or not?
        // if got the we will need to refresh the transaction, if not we can just
        // ignore, as we will fetch it when open the transaction date.
        String txnDate;

        for(int i=0; i<dateList.length; i++) {
          txnDate = Globals.dfyyyyMMdd.formatLocal(dateList[i].date);
          if (TransactionSharedPreferences.checkTransaction(txnDate)) {
            Log.info(message: " ℹ️ Fetch for $txnDate");
            // we have this transaction in cache, refresh the transaction
            await _transactionHTTP.fetchTransaction(
              date: txnDate,
              force: true
            ).then((result) {
              // stored this to local storage
              Log.success(message: " ℹ️ Fetch for $txnDate");
              TransactionSharedPreferences.setTransaction(
                date: txnDate,
                txn: result,
              );
            },);
          }
        }
      },);

      // once finished, we can set the max ID to the current max ID
      TransactionSharedPreferences.setMaxID(id: currentMaxID);
    }

    // just return true so we can load the transaction input widget
    return true;
  }
}