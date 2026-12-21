import SwiftUI
struct Limit:Decodable {
 let used:Double,reset:String,end:Double
 var left:Int {max(0,100-Int(used.rounded()))}
 var valid:Bool {end>Date().timeIntervalSince1970}
}
struct Row:Decodable {let name,cost,tokens:String}
struct Bill:Decodable {let rows:[Row],total,tokens:String,partial:Bool}
func read<T:Decodable>(_ arg:String)->T? {
 let p=Process(),pipe=Pipe()
 p.executableURL=URL(fileURLWithPath:"/usr/bin/python3")
 p.arguments=[Bundle.main.resourceURL!.appendingPathComponent("read.py").path,arg]
 p.standardOutput=pipe
 do {try p.run();let data=pipe.fileHandleForReading.readDataToEndOfFile();p.waitUntilExit()
 return try JSONDecoder().decode(T.self,from:data)}catch{return nil}
}
@MainActor class DataStore:ObservableObject {
 @Published var limits=[Limit]()
 @Published var bill:Bill?
 @Published var days=1
 @Published var busy=false
 @Published var time="正在读取"
 @Published var failed=false
 @Published var loading=true
 var serial=0
 init(){
 if CommandLine.arguments.contains("--preview"){
 limits=[Limit(used:32,reset:"18:00",end:4102444800),Limit(used:18,reset:"周日 09:00",end:4102444800)]
 bill=Bill(rows:[Row(name:"整理项目文档",cost:"$0.52",tokens:"104K"),Row(name:"测试搜索功能",cost:"$0.34",tokens:"68K")],total:"$0.86",tokens:"172,000",partial:false);loading=false;time="示例数据"
 }else{
 refresh()
 Timer.scheduledTimer(withTimeInterval:300,repeats:true){_ in Task{@MainActor in self.refresh()}}
 }
 }
 func cost(){
 serial+=1;let id=serial,d=String(days)
 loading=true
 DispatchQueue.global().async{
 let b:Bill?=read(d)
 DispatchQueue.main.async{if self.serial==id{self.bill=b;self.loading=false}}
 }
 }
 func refresh(){
 guard !busy else{return}
 busy=true;cost()
 DispatchQueue.global().async{
 let l:[Limit]?=read("quota")
 DispatchQueue.main.async{
 self.busy=false
 if let l,l.count==2 {self.limits=l;self.failed=false;self.time=Date().formatted(date:.omitted,time:.shortened)+" 更新"}
 else{self.failed=true}
 }
 }
 }
}
struct Panel:View {
 @ObservedObject var s:DataStore
 func card(_ title:String,_ i:Int)->some View {
 let q=s.limits.indices.contains(i) && s.limits[i].valid ? s.limits[i]:nil
 let color:Color=(q?.left ?? 100)<20 ? .orange : .teal
 return VStack(alignment:.leading,spacing:7){
 Text(title+"剩余").font(.system(size:12,weight:.medium)).foregroundStyle(.secondary)
 HStack(alignment:.lastTextBaseline,spacing:5){
 Text(q.map{"\($0.left)%"} ?? "—").font(.system(size:26,weight:.semibold,design:.rounded))
 Spacer(minLength:0)
 Text(q.map{"已用 \(100-$0.left)%"} ?? "").font(.system(size:11)).foregroundStyle(.secondary)
 }
 GeometryReader{g in ZStack(alignment:.leading){Capsule().fill(Color.secondary.opacity(0.15));Capsule().fill(color).frame(width:g.size.width*CGFloat(q?.left ?? 0)/100)}}.frame(height:5)
 Text(q.map{$0.reset+" 重置"} ?? "等待更新").font(.system(size:11)).foregroundStyle(.secondary)
 }.padding(12).background(Color.primary.opacity(0.052),in:RoundedRectangle(cornerRadius:13))
 }
 var body:some View{
 VStack(alignment:.leading,spacing:14){
 HStack{
 Image(systemName:"chart.bar.fill").foregroundStyle(.teal)
 Text("Codex Usage Mini").font(.system(size:16,weight:.semibold))
 Spacer()
 Text(s.busy ? "刷新中…" : s.failed ? "额度读取失败" : s.time).font(.caption).foregroundStyle(.secondary)
 Button{ s.refresh() }label:{Image(systemName:"arrow.clockwise")}.disabled(s.busy).help("立即刷新")
 }
 HStack(spacing:10){card("5 小时",0);card("每周",1)}
 HStack(spacing:3){
 ForEach([1,7,30],id:\.self){d in
 Button{if s.days != d{s.days=d;s.bill=nil;s.cost()}}label:{
 Text(d==1 ? "今天" : "近 \(d) 天").font(.system(size:12,weight:.medium)).frame(maxWidth:.infinity).padding(.vertical,5).background(s.days==d ? Color(nsColor:.controlBackgroundColor) : Color.clear,in:RoundedRectangle(cornerRadius:6)).contentShape(Rectangle())
 }
 }
 }.padding(3).background(Color.primary.opacity(0.07),in:RoundedRectangle(cornerRadius:8))
 if let b=s.bill{
 HStack(alignment:.bottom){
 VStack(alignment:.leading,spacing:3){
 Text("本机估价 · USD").foregroundStyle(.secondary)
 Text(b.total).font(.system(size:28,weight:.semibold,design:.rounded))}
 Spacer()
 Text(b.tokens+" tokens").font(.system(size:12)).foregroundStyle(.secondary).padding(.bottom,3)
 }
 Divider()
 HStack{Text("任务 · 按对话");Spacer();Text("Tokens").frame(width:62,alignment:.trailing);Text("估价").frame(width:68,alignment:.trailing)}.font(.system(size:11)).foregroundStyle(.secondary)
 if b.rows.isEmpty{Text("暂无任务明细").foregroundStyle(.secondary)}
 else{
 let list=VStack(spacing:0){
 ForEach(b.rows.indices,id:\.self){i in
 let r=b.rows[i]
 HStack{
 Text(r.name).lineLimit(1).truncationMode(.middle).help(r.name)
 Spacer(minLength:0)
 Text(r.tokens).foregroundStyle(.secondary).frame(width:62,alignment:.trailing)
 Text(r.cost).fontWeight(.medium).frame(width:68,alignment:.trailing)
 }.font(.system(size:12)).frame(height:32)
 }
 }
 if b.rows.count>7{ScrollView{list}.frame(height:224)}else{list}
 }
 if b.partial{Text("部分任务或价格缺失").foregroundStyle(.orange)}
 }else{Text(s.loading ? "正在统计本机对话…" : "读取失败，请检查 CodexBar").foregroundStyle(.secondary)}
 Divider()
 HStack{
 Text("按 API 标价估算，非实际账单").help("额度为账号用量。任务按本机记录统计，含缓存 Token，无法精确拆分订阅额度。")
 Spacer()
 Button("退出"){NSApplication.shared.terminate(nil)}
 }.font(.system(size:11)).foregroundStyle(.secondary)
 }.monospacedDigit().buttonStyle(.plain).padding(18).frame(width:376)
 }
}
@MainActor class Delegate:NSObject,NSApplicationDelegate{
 let s=DataStore(),item=NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength),pop=NSPopover()
 var observer:Any?
 func applicationDidFinishLaunching(_ n:Notification){
 let panel=Panel(s:s)
 let host=NSHostingController(rootView:panel)
 host.sizingOptions=[.preferredContentSize]
 pop.contentViewController=host;pop.behavior = .transient
 item.button?.target=self;item.button?.action=#selector(toggle)
 observer=s.objectWillChange.sink{[weak self] _ in DispatchQueue.main.async{self?.update()}}
 update()
 if CommandLine.arguments.contains("--preview"){
 let r=ImageRenderer(content:panel.background(Color(nsColor:.windowBackgroundColor)))
 r.scale=2
 if let im=r.nsImage,let data=im.tiffRepresentation{try? data.write(to:URL(fileURLWithPath:CommandLine.arguments.last!))}
 NSApp.terminate(nil)
 }
 }
 func update(){
 let a=s.limits.map{$0.valid ? "\($0.left)%" : "—"}
 item.button?.title=(s.failed ? "! " : "")+(a.isEmpty ? "◴" : a.joined(separator:" · "))
 item.button?.toolTip="Codex 剩余 · 5 小时 / 每周 · "+s.time
 }
 @objc func toggle(){if pop.isShown{pop.performClose(nil)}else if let b=item.button{pop.show(relativeTo:b.bounds,of:b,preferredEdge:.minY)}}
}
@main struct Start{
 @MainActor static func main(){let app=NSApplication.shared;let d=Delegate();app.delegate=d;app.run()}
}
