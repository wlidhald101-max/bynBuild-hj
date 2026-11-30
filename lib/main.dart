import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';

const gold = Color(0xFFE7BD62);
const purple = Color(0xFF211332);
const panel = Color(0xFF302044);
const bg = Color(0xFF160D21);
final notifications = FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  const android = AndroidInitializationSettings('@mipmap/ic_launcher');
  await notifications.initialize(const InitializationSettings(android: android));
  runApp(const ClashApp());
}

class ClashApp extends StatefulWidget {
  const ClashApp({super.key});
  @override
  State<ClashApp> createState() => _ClashAppState();
}

class _ClashAppState extends State<ClashApp> {
  int tab = 0;
  bool english = false;
  bool loaded = false;
  int townHall = 15, builders = 5;
  String playerName = '', playerTag = '', clanTag = '';
  List<Map<String, dynamic>> upgrades = [], bases = [], clans = [], tasks = [];
  final pages = const ['الرئيسية', 'قريتي', 'التطوير', 'المخططات', 'الاستراتيجيات', 'المجتمع'];
  String tr(String ar, String en) => english ? en : ar;

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    Map<String, dynamic> decode(String key) {
      try { return {'v': jsonDecode(p.getString(key) ?? '[]')}; } catch (_) { return {'v': []}; }
    }
    setState(() {
      townHall = p.getInt('th') ?? 15; builders = p.getInt('builders') ?? 5;
      playerName = p.getString('name') ?? ''; playerTag = p.getString('tag') ?? ''; clanTag = p.getString('clan') ?? '';
      upgrades = List<Map<String,dynamic>>.from(decode('upgrades')['v'].map((e)=>Map<String,dynamic>.from(e)));
      bases = List<Map<String,dynamic>>.from(decode('bases')['v'].map((e)=>Map<String,dynamic>.from(e)));
      clans = List<Map<String,dynamic>>.from(decode('clans')['v'].map((e)=>Map<String,dynamic>.from(e)));
      tasks = List<Map<String,dynamic>>.from(decode('tasks')['v'].map((e)=>Map<String,dynamic>.from(e)));
      loaded = true;
    });
  }
  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('th', townHall); await p.setInt('builders', builders);
    await p.setString('name', playerName); await p.setString('tag', playerTag); await p.setString('clan', clanTag);
    for (final e in {'upgrades':upgrades,'bases':bases,'clans':clans,'tasks':tasks}.entries) { await p.setString(e.key,jsonEncode(e.value)); }
  }
  int get activeUpgrades => upgrades.where((e)=>DateTime.parse(e['end']).isAfter(DateTime.now())).length;
  Duration get remainingTotal {
    var seconds = 0;
    for (final u in upgrades) { final d=DateTime.parse(u['end']).difference(DateTime.now()).inSeconds; if(d>0) seconds+=d; }
    return Duration(seconds:(seconds/builders.clamp(1,10)).ceil());
  }
  String duration(Duration d) {
    if(d.isNegative || d==Duration.zero) return tr('مكتمل','Complete');
    final days=d.inDays, hours=d.inHours%24, mins=d.inMinutes%60;
    return '${days>0?'$days ${tr('يوم','d')} ':''}${hours>0?'$hours ${tr('س','h')} ':''}$mins ${tr('د','m')}';
  }
  Future<void> addUpgrade(String name, int hours) async {
    final end=DateTime.now().add(Duration(hours:hours));
    final id=DateTime.now().millisecondsSinceEpoch.remainder(1000000);
    upgrades.add({'id':id,'name':name,'end':end.toIso8601String()});
    try {
      await notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
      await notifications.zonedSchedule(id,name,tr('اكتمل وقت التطوير!','Upgrade timer finished!'),tz.TZDateTime.from(end,tz.local),
        const NotificationDetails(android:AndroidNotificationDetails('upgrades','Upgrade reminders',channelDescription:'Village upgrade timers',importance:Importance.high,priority:Priority.high)),
        androidScheduleMode:AndroidScheduleMode.inexactAllowWhileIdle);
    } catch (_) {}
    await save(); setState((){});
  }
  void go(int i) => setState(()=>tab=i);

  @override
  Widget build(BuildContext context) {
    if(!loaded) return const MaterialApp(home:Scaffold(backgroundColor:bg,body:Center(child:CircularProgressIndicator(color:gold))));
    final titles=[tr('الرئيسية','Home'),tr('قريتي','My Village'),tr('حاسبة التطوير','Upgrade Timer'),tr('المخططات','Base Plans'),tr('الاستراتيجيات','Strategies'),tr('الكلانات','Clans')];
    final bodies=[_home(),_village(),_upgrades(),_bases(),_strategies(),_community()];
    return MaterialApp(debugShowCheckedModeBanner:false, title:'Clash Assistant', theme:ThemeData(useMaterial3:true,brightness:Brightness.dark,scaffoldBackgroundColor:bg,colorScheme:ColorScheme.fromSeed(seedColor:gold,brightness:Brightness.dark),fontFamily:'Roboto'),
      builder:(context,child)=>Directionality(textDirection:english?TextDirection.ltr:TextDirection.rtl,child:child!),
      home:Scaffold(appBar:AppBar(backgroundColor:bg,title:Row(children:[const Icon(Icons.shield_moon,color:gold),const SizedBox(width:9),const Text('CLASH ',style:TextStyle(color:gold,fontWeight:FontWeight.w900,letterSpacing:1.2)),const Text('ASSISTANT',style:TextStyle(fontWeight:FontWeight.w800))]),actions:[IconButton(tooltip:'Language',onPressed:()=>setState(()=>english=!english),icon:const Icon(Icons.language,color:gold))]),
        body:SafeArea(child:AnimatedSwitcher(duration:const Duration(milliseconds:220),child:KeyedSubtree(key:ValueKey(tab),child:CustomScrollView(slivers:[SliverToBoxAdapter(child:Padding(padding:const EdgeInsets.fromLTRB(16,10,16,24),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Text(titles[tab],style:const TextStyle(fontSize:24,fontWeight:FontWeight.w900,color:gold)),const SizedBox(height:14),bodies[tab]])))])))),
        bottomNavigationBar:NavigationBar(backgroundColor:purple,indicatorColor:gold.withOpacity(.18),selectedIndex:tab,onDestinationSelected:go,destinations:[
          NavigationDestination(icon:const Icon(Icons.home_outlined),selectedIcon:const Icon(Icons.home,color:gold),label:tr('الرئيسية','Home')),
          NavigationDestination(icon:const Icon(Icons.home_work_outlined),selectedIcon:const Icon(Icons.home_work,color:gold),label:tr('قريتي','Village')),
          NavigationDestination(icon:const Icon(Icons.timer_outlined),selectedIcon:const Icon(Icons.timer,color:gold),label:tr('التطوير','Timers')),
          NavigationDestination(icon:const Icon(Icons.map_outlined),selectedIcon:const Icon(Icons.map,color:gold),label:tr('المخططات','Bases')),
          NavigationDestination(icon:const Icon(Icons.auto_awesome_outlined),selectedIcon:const Icon(Icons.auto_awesome,color:gold),label:tr('الهجوم','Attack')),
          NavigationDestination(icon:const Icon(Icons.groups_outlined),selectedIcon:const Icon(Icons.groups,color:gold),label:tr('الكلانات','Clans')),
        ]));
  }

  Widget _card(Widget child) => Container(margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(20),border:Border.all(color:gold.withOpacity(.18))),child:child);
  Widget _stat(String label,String value,IconData icon) => Expanded(child:_card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:gold),const SizedBox(height:8),Text(value,style:const TextStyle(fontSize:21,fontWeight:FontWeight.bold)),Text(label,style:TextStyle(color:Colors.white.withOpacity(.65),fontSize:12))])));
  Widget _button(String text,VoidCallback onTap,{IconData icon=Icons.add}) => FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:gold,foregroundColor:bg,padding:const EdgeInsets.symmetric(horizontal:16,vertical:13),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14))),onPressed:onTap,icon:Icon(icon,size:18),label:Text(text,style:const TextStyle(fontWeight:FontWeight.bold)));
  Widget _home()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('YOUR KINGDOM AWAITS',style:TextStyle(color:gold,fontWeight:FontWeight.w900,letterSpacing:1.4)),const SizedBox(height:8),Text(playerName.isEmpty?tr('مرحباً أيها القائد!','Welcome, Chief!'):'${tr('مرحباً','Welcome')}, $playerName',style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)),const SizedBox(height:5),Text(tr('خطّط لترقياتك، نظّم قريتك، وكن مستعداً للمعركة.','Plan upgrades, organize your village, and prepare for battle.'),style:TextStyle(color:Colors.white.withOpacity(.7)))])),
    Row(children:[_stat(tr('مستوى القرية','Town Hall'),'TH $townHall',Icons.castle),const SizedBox(width:8),_stat(tr('البنّاؤون','Builders'),'$builders',Icons.engineering),const SizedBox(width:8),_stat(tr('تطوير نشط','Active'),'$activeUpgrades',Icons.timer)]),
    _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('الوقت التقديري للترقيات المسجلة','Estimated time for listed upgrades'),style:const TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:8),Text(duration(remainingTotal),style:const TextStyle(fontSize:27,color:gold,fontWeight:FontWeight.w900)),Text(tr('تقدير تقريبي حسب عدد البنّائين؛ أضف ترقياتك لتحديث الحساب.','Approximation based on builder count; add upgrades to update.'),style:TextStyle(fontSize:12,color:Colors.white.withOpacity(.6)))])),
    _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('اختصارات القائد','Chief shortcuts'),style:const TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:12),Wrap(spacing:8,runSpacing:8,children:[_button(tr('إضافة ترقية','Add upgrade'),()=>go(2)),_button(tr('حفظ مخطط','Save base'),()=>go(3),icon:Icons.map),_button(tr('ملفي','My profile'),()=>go(1),icon:Icons.person)])])),
    _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('مهام اليوم','Daily tasks'),style:const TextStyle(fontWeight:FontWeight.bold)),...tasks.take(4).map((t)=>CheckboxListTile(contentPadding:EdgeInsets.zero,activeColor:gold,value:t['done']==true,title:Text(t['name']),onChanged:(v){t['done']=v;save();setState((){});})),if(tasks.isEmpty)Text(tr('أضف مهامك اليومية من هنا.','Add your daily tasks here.'),style:TextStyle(color:Colors.white.withOpacity(.6))),TextButton.icon(onPressed:_addTask,icon:const Icon(Icons.add,color:gold),label:Text(tr('إضافة مهمة','Add task'),style:const TextStyle(color:gold))) ]))
  ]);

  Widget _village()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    _card(Column(children:[const Icon(Icons.shield_moon,size:64,color:gold),const SizedBox(height:8),Text('Town Hall $townHall',style:const TextStyle(fontSize:25,fontWeight:FontWeight.w900,color:gold)),Text(tr('ملف قريتك','Your village profile'))])),
    _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('بيانات اللاعب','Player details'),style:const TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:8),_field(tr('اسم اللاعب','Player name'),playerName,(v)=>playerName=v),_field(tr('Player Tag (مثال #ABC123)','Player Tag (e.g. #ABC123)'),playerTag,(v)=>playerTag=v),_field(tr('Clan Tag','Clan Tag'),clanTag,(v)=>clanTag=v),const SizedBox(height:8),_button(tr('حفظ الملف','Save profile'),()async{await save();if(mounted)_toast(tr('تم حفظ الملف على هذا الجهاز','Profile saved on this device'));},icon:Icons.save)])),
    _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('إعدادات القرية','Village settings'),style:const TextStyle(fontWeight:FontWeight.bold)),Text('${tr('مستوى Town Hall','Town Hall level')}: $townHall'),Slider(value:townHall.toDouble(),min:1,max:18,divisions:17,label:'$townHall',activeColor:gold,onChanged:(v)=>setState(()=>townHall=v.round())),Text('${tr('عدد البنّائين','Number of builders')}: $builders'),Slider(value:builders.toDouble(),min:1,max:8,divisions:7,label:'$builders',activeColor:gold,onChanged:(v)=>setState(()=>builders=v.round())),_button(tr('حفظ الإعدادات','Save settings'),save,icon:Icons.save)])),
    _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('ملخص التطويرات المسجلة','Upgrade summary'),style:const TextStyle(fontWeight:FontWeight.bold)),Text('${tr('عدد الترقيات','Upgrades')}: ${upgrades.length}'),Text('${tr('المكتمل منها','Completed')}: ${upgrades.where((e)=>!DateTime.parse(e['end']).isAfter(DateTime.now())).length}'),Text('${tr('المتبقي','Remaining')}: ${duration(remainingTotal)}')]))
  ]);

  Widget _upgrades()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('حاسبة وقت التطوير','Upgrade time calculator'),style:const TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:8),Text(tr('أدخل اسم المبنى أو البطل والمدة التي تظهر داخل اللعبة. يحسب التطبيق الوقت المتبقي ويذكّرك عند الانتهاء.','Enter the building/hero name and the duration shown in-game. The app counts down and reminds you when it ends.'),style:TextStyle(color:Colors.white.withOpacity(.65))),const SizedBox(height:12),_button(tr('إضافة ترقية جديدة','Add new upgrade'),_addUpgrade)])),
    Row(children:[_stat(tr('قيد التنفيذ','In progress'),'$activeUpgrades',Icons.hourglass_top),const SizedBox(width:8),_stat(tr('عدد البنّائين','Builders'),'$builders',Icons.engineering)]),
    ...upgrades.map((u)=>_UpgradeTile(item:u,refresh:(){setState((){});save();},delete:()async{await notifications.cancel(u['id']);upgrades.remove(u);await save();setState((){});})),
    if(upgrades.isEmpty)_card(Center(child:Text(tr('لا توجد ترقيات بعد. أضف أول ترقية!','No upgrades yet. Add your first one!')))),
    _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('الوقت الإجمالي التقديري','Estimated total time'),style:const TextStyle(fontWeight:FontWeight.bold)),Text(duration(remainingTotal),style:const TextStyle(fontSize:25,color:gold,fontWeight:FontWeight.w900)),Text(tr('يُقسم مجموع الأوقات المتبقية على عدد البنّائين. لا يشمل الترقيات غير المسجلة أو مدد اللعبة غير المدخلة.','Sum of remaining durations divided by builder count. Unlisted upgrades and unentered game durations are excluded.'),style:TextStyle(fontSize:12,color:Colors.white.withOpacity(.6)))]))
  ]);

  Widget _bases()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('مكتبة مخططاتك','Your base library'),style:const TextStyle(fontWeight:FontWeight.bold)),Text(tr('احفظ رابط المخطط الرسمي من اللعبة أو أضف رابط صورة/صفحة معاينة تملكه. لا نعرض مخططات وهمية.','Save an official in-game layout link or add a preview URL you own. No fake base plans are listed.'),style:TextStyle(color:Colors.white.withOpacity(.65))),const SizedBox(height:10),_button(tr('إضافة مخطط','Add base'),_addBase)])),
    ...bases.map((b)=>_card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text(b['name'],style:const TextStyle(fontWeight:FontWeight.bold,fontSize:17))),IconButton(onPressed:(){b['fav']=!(b['fav']==true);save();setState((){});},icon:Icon(b['fav']==true?Icons.star:Icons.star_border,color:gold)),IconButton(onPressed:(){bases.remove(b);save();setState((){});},icon:const Icon(Icons.delete_outline))]),Text('TH ${b['th']} • ${b['type']}'),if((b['image']??'').toString().isNotEmpty)ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.network(b['image'],height:145,width:double.infinity,fit:BoxFit.cover,errorBuilder:(_,__,___)=>_previewPlaceholder())),if((b['image']??'').toString().isEmpty)_previewPlaceholder(),const SizedBox(height:8),Wrap(spacing:8,children:[OutlinedButton.icon(onPressed:()=>_copy(b['url']),icon:const Icon(Icons.copy),label:Text(tr('نسخ الرابط','Copy link'))),OutlinedButton.icon(onPressed:()=>_share('${b['name']}\n${b['url']}'),icon:const Icon(Icons.share),label:Text(tr('مشاركة','Share'))),if((b['url']??'').toString().startsWith('http'))OutlinedButton.icon(onPressed:()=>_open(b['url']),icon:const Icon(Icons.open_in_new),label:Text(tr('فتح','Open')))])]))),
    if(bases.isEmpty)_card(Center(child:Text(tr('مكتبتك فارغة. أضف رابط مخططك المفضل.','Your library is empty. Add a favorite base link.'))))
  ]);
  Widget _previewPlaceholder()=>Container(height:110,decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(12)),child:const Center(child:Icon(Icons.grid_4x4,color:gold,size:42)));

  final strategyData = const [
    ['هجوم جوي','Air attack','TH 10–18','بالون • تنين • مينيون','ابدأ بتحديد مسار الدفاعات الجوية، ثم افتح المسار بوحدات الدعم، وأنزل القوات الرئيسية من جهة واحدة. احتفظ بالتعاويذ للحظة دخول القوات قلب القرية.'],
    ['هجوم أرضي','Ground attack','TH 9–18','غولم • ساحر • بيكا','نظّف المباني الخارجية لتوجيه القوات نحو القلب. استخدم وحدات الدبابة لامتصاص الضرر، ثم ادعمها بوحدات الضرر والتعاويذ حسب كثافة الدفاعات.'],
    ['حرب الكلان','Clan war','كل المستويات','استطلاع • قمع • تنفيذ','افحص الفخاخ ومسار القوات أولاً. اختر قاعدة هدف مناسبة لقدرات جيشك، وحدد نقطة الدخول وخطة النجوم قبل بدء الهجوم.'],
    ['حماية الموارد','Resource farming','كل المستويات','جيش منخفض التكلفة','استهدف المخازن والمناجم المكشوفة، ولا تستخدم جيشاً أغلى من الموارد المتوقع جمعها. انسحب عند تحقيق هدف الموارد.'],
  ];
  Widget _strategies()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[_card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('دليل الاستراتيجيات','Strategy guide'),style:const TextStyle(fontWeight:FontWeight.bold)),Text(tr('إرشادات عامة قابلة للتطبيق والتعديل. التشكيلات الدقيقة تتغير مع تحديثات اللعبة ومستوى قواتك.','General guidance to adapt. Exact army compositions change with game updates and troop levels.'),style:TextStyle(color:Colors.white.withOpacity(.65)))])),...strategyData.map((s)=>_card(ExpansionTile(tilePadding:EdgeInsets.zero,collapsedIconColor:gold,iconColor:gold,title:Text(tr(s[0],s[1]),style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text('${s[2]} • ${s[3]}'),children:[Padding(padding:const EdgeInsets.only(bottom:12),child:Text(tr(s[4],s[4]),style:const TextStyle(height:1.5)))])))]);

  Widget _community()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    _card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('صفحات الكلانات','Clan pages'),style:const TextStyle(fontWeight:FontWeight.bold)),Text(tr('أنشئ بطاقة تعريف لكلانك على هذا الجهاز أو احفظ بيانات كلان تريد متابعته. البحث المباشر وطلبات الانضمام الرسمية تحتاج اتصالاً بخدمة Supercell أو خادماً خاصاً.','Create a local clan profile or save a clan you follow. Live search and official join requests require Supercell service access or a backend.'),style:TextStyle(color:Colors.white.withOpacity(.65))),const SizedBox(height:10),_button(tr('إضافة صفحة كلان','Create clan page'),_addClan)])),
    ...clans.map((c)=>_card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text(c['name'],style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18))),IconButton(onPressed:(){clans.remove(c);save();setState((){});},icon:const Icon(Icons.delete_outline))]),Text('${c['tag']} • ${c['language']}'),Text(c['about']),const SizedBox(height:8),Wrap(spacing:8,children:[OutlinedButton.icon(onPressed:()=>_copy(c['tag']),icon:const Icon(Icons.copy),label:Text(tr('نسخ الوسم','Copy tag'))),])]))),
    if(clans.isEmpty)_card(Center(child:Text(tr('لا توجد صفحات كلانات محفوظة.','No saved clan pages yet.')))),
  ]);

  Widget _field(String label,String initial,ValueChanged<String> onChanged)=>Padding(padding:const EdgeInsets.only(bottom:10),child:TextFormField(initialValue:initial,decoration:InputDecoration(labelText:label,border:OutlineInputBorder(borderRadius:BorderRadius.circular(13)),filled:true,fillColor:bg),onChanged:onChanged));
  Future<void> _addUpgrade() async {
    final name=TextEditingController(),hours=TextEditingController(text:'24');
    final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(backgroundColor:panel,title:Text(tr('ترقية جديدة','New upgrade')),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:name,decoration:InputDecoration(labelText:tr('اسم المبنى أو البطل','Building or hero name'))),TextField(controller:hours,keyboardType:TextInputType.number,decoration:InputDecoration(labelText:tr('المدة بالساعات','Duration in hours')))]),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr('إلغاء','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(tr('إضافة','Add')))]));
    final h=int.tryParse(hours.text);if(ok==true&&name.text.trim().isNotEmpty&&h!=null&&h>0&&h<=8760){await addUpgrade(name.text.trim(),h);}
  }
  Future<void> _addBase() async {
    final name=TextEditingController(),url=TextEditingController(),image=TextEditingController(),type=ValueNotifier<String>('دفاعية');
    final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(backgroundColor:panel,title:Text(tr('إضافة مخطط','Add base')),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:name,decoration:InputDecoration(labelText:tr('اسم المخطط','Base name'))),TextField(controller:url,decoration:InputDecoration(labelText:tr('رابط المخطط الرسمي أو الرابط','Official layout link / URL'))),TextField(controller:image,decoration:InputDecoration(labelText:tr('رابط صورة المعاينة (اختياري)','Preview image URL (optional)'))),ValueListenableBuilder(valueListenable:type,builder:(c,v,_)=>DropdownButtonFormField<String>(value:v,items:['دفاعية','حروب','حماية موارد','هجومية'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v)=>type.value=v??'دفاعية',decoration:InputDecoration(labelText:tr('التصنيف','Category'))))])),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr('إلغاء','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(tr('حفظ','Save')))]));
    if(ok==true&&name.text.trim().isNotEmpty&&url.text.trim().isNotEmpty){bases.insert(0,{'name':name.text.trim(),'url':url.text.trim(),'image':image.text.trim(),'th':townHall,'type':type.value,'fav':false});await save();setState((){});}
  }
  Future<void> _addClan() async {
    final name=TextEditingController(),tag=TextEditingController(),about=TextEditingController(),lang=TextEditingController(text:'عربي');
    final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(backgroundColor:panel,title:Text(tr('صفحة كلان جديدة','New clan page')),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:name,decoration:InputDecoration(labelText:tr('اسم الكلان','Clan name'))),TextField(controller:tag,decoration:const InputDecoration(labelText:'Clan Tag')),TextField(controller:lang,decoration:InputDecoration(labelText:tr('اللغة','Language'))),TextField(controller:about,decoration:InputDecoration(labelText:tr('نبذة ومتطلبات الانضمام','Description / requirements')))])),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr('إلغاء','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(tr('إنشاء','Create')))]));
    if(ok==true&&name.text.trim().isNotEmpty){clans.insert(0,{'name':name.text.trim(),'tag':tag.text.trim(),'language':lang.text.trim(),'about':about.text.trim()});await save();setState((){});}
  }
  Future<void> _addTask() async {final c=TextEditingController();final ok=await showDialog<bool>(context:context,builder:(x)=>AlertDialog(backgroundColor:panel,title:Text(tr('مهمة يومية','Daily task')),content:TextField(controller:c,decoration:InputDecoration(labelText:tr('اسم المهمة','Task name'))),actions:[TextButton(onPressed:()=>Navigator.pop(x,false),child:Text(tr('إلغاء','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(x,true),child:Text(tr('إضافة','Add')))]));if(ok==true&&c.text.trim().isNotEmpty){tasks.add({'name':c.text.trim(),'done':false});await save();setState((){});}}

  Future<void> _copy(String text) async {await Clipboard.setData(ClipboardData(text:text));_toast(tr('تم النسخ','Copied'));}
  Future<void> _share(String text) async {await Share.share(text);}
  Future<void> _open(String raw) async {final uri=Uri.tryParse(raw);if(uri!=null&&await canLaunchUrl(uri)){await launchUrl(uri,mode:LaunchMode.externalApplication);}else{_toast(tr('تعذر فتح الرابط','Could not open link'));}}
  void _toast(String text){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(text),backgroundColor:panel));}
}

class _UpgradeTile extends StatefulWidget {
  final Map<String,dynamic> item; final VoidCallback refresh,delete;
  const _UpgradeTile({required this.item,required this.refresh,required this.delete});
  @override State<_UpgradeTile> createState()=>_UpgradeTileState();
}
class _UpgradeTileState extends State<_UpgradeTile>{Timer? timer;Duration left=Duration.zero;
  @override void initState(){super.initState();_tick();timer=Timer.periodic(const Duration(seconds:1),(_)=>_tick());}
  void _tick(){final end=DateTime.parse(widget.item['end']);final d=end.difference(DateTime.now());if(mounted)setState(()=>left=d.isNegative?Duration.zero:d);}
  @override void dispose(){timer?.cancel();super.dispose();}
  String fmt(Duration d)=>d==Duration.zero?'مكتمل':'${d.inDays}ي ${d.inHours%24}س ${d.inMinutes%60}د ${d.inSeconds%60}ث';
  @override Widget build(BuildContext context)=>Container(margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(16)),child:Row(children:[const Icon(Icons.construction,color:gold),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(widget.item['name'],style:const TextStyle(fontWeight:FontWeight.bold)),Text(fmt(left),style:TextStyle(color:left==Duration.zero?Colors.greenAccent:gold))])),IconButton(onPressed:widget.delete,icon:const Icon(Icons.delete_outline))]));
}
