import AppKit
import ApplicationServices
import CoreGraphics


func attribute(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
    var v: CFTypeRef?
    return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
}
func element(_ e: AXUIElement, _ name: String) -> AXUIElement? {
    guard let v = attribute(e,name), CFGetTypeID(v) == AXUIElementGetTypeID() else{return nil}
    return (v as! AXUIElement)
}
func string(_ e: AXUIElement, _ name: String) -> String? {attribute(e,name) as? String}
func bool(_ e: AXUIElement, _ name: String) -> Bool? {(attribute(e,name) as? NSNumber)?.boolValue}
func point(_ e: AXUIElement, _ name: String) -> CGPoint? {
    guard let v=attribute(e,name),CFGetTypeID(v)==AXValueGetTypeID() else{return nil}
    var p=CGPoint.zero
    return AXValueGetValue(v as! AXValue,.cgPoint,&p) ? p:nil
}
func size(_ e: AXUIElement, _ name: String) -> CGSize? {
    guard let v=attribute(e,name),CFGetTypeID(v)==AXValueGetTypeID() else{return nil}
    var s=CGSize.zero
    return AXValueGetValue(v as! AXValue,.cgSize,&s) ? s:nil
}
func frame(_ e: AXUIElement) -> CGRect? {
    guard let p=point(e,"AXPosition"),let s=size(e,"AXSize"),s.width>0,s.height>0 else{return nil}
    return CGRect(origin:p,size:s)
}
func settable(_ e: AXUIElement, _ name: String) -> Bool {
    var b=DarwinBoolean(false)
    return AXUIElementIsAttributeSettable(e,name as CFString,&b) == .success && b.boolValue
}
func setFrame(_ e: AXUIElement,_ r:CGRect) -> Bool {
    var p=r.origin,s=r.size
    guard let pv=AXValueCreate(.cgPoint,&p),let sv=AXValueCreate(.cgSize,&s) else{return false}
    _=AXUIElementSetAttributeValue(e,"AXPosition" as CFString,pv)
    let ok=AXUIElementSetAttributeValue(e,"AXSize" as CFString,sv)==AXError.success
    _=AXUIElementSetAttributeValue(e,"AXPosition" as CFString,pv)
    return ok
}
func closeEnough(_ a:CGRect,_ b:CGRect)->Bool {
    abs(a.minX-b.minX)<8 && abs(a.minY-b.minY)<8 && abs(a.width-b.width)<8 && abs(a.height-b.height)<8
}
func protectedIdentity(_ bundle:String,_ name:String)->Bool {
    let b=bundle.lowercased(),n=name.lowercased()
    if ["com.apple.finder","com.apple.dock","com.apple.loginwindow","com.apple.windowmanager","com.apple.controlcenter","com.apple.systemuiserver","com.apple.securityagent","com.obsproject.obs-studio","com.microsoft.onedrive","io.tailscale.ipn.macos","org.keepassxc.keepassxc"].contains(b){return true}
    return ["rgl","onedrive","tailscale","obs","amphetamin","adguard","ollama","qbittorrent","syncthing","timemachine","time machine"].contains{n.hasPrefix($0)||b.hasPrefix("lab.rgl.")||b.contains($0.replacingOccurrences(of:" ",with:""))}
}
func quartzVisible(_ f:CGRect, primaryTop:CGFloat)->CGRect {
    CGRect(x:f.minX,y:primaryTop-f.maxY,width:f.width,height:f.height)
}
struct Hit {
    let kind:String,button:AXUIElement,window:AXUIElement,app:AXUIElement
    let pid:pid_t,buttonFrame:CGRect
}
struct SavedFrame {
    let window:AXUIElement,pid:pid_t,original:CGRect,maximized:CGRect
}

final class Manager:NSObject,NSApplicationDelegate {
    var tap:CFMachPort?, source:CFRunLoopSource?,timer:Timer?,item:NSStatusItem!
    var pending:Hit?, swallowUp=false
    var saved=[SavedFrame]()
    var closeCount=0,maxCount=0
    var enabled=true
    var lastState=""
    var lastPrompt=false
    let system=AXUIElementCreateSystemWide()
    func applicationDidFinishLaunching(_ notification:Notification){
        AXUIElementSetMessagingTimeout(system,0.12)
        item=NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        item.button?.image=NSImage(systemSymbolName:"macwindow",accessibilityDescription:"RGL Window Manager")
        item.button?.image?.isTemplate=true
        item.button?.toolTip="RGL Window Manager"
        rebuildMenu()
        refresh()
        timer=Timer.scheduledTimer(withTimeInterval:3,repeats:true){[weak self] _ in self?.refresh()}
        if !AXIsProcessTrusted(){requestAccess()}
    }
    func rebuildMenu(){
        let m=NSMenu()
        let title=NSMenuItem(title:"RGL Window Manager",action:nil,keyEquivalent:"");title.isEnabled=false;m.addItem(title)
        let state=NSMenuItem(title:lastState.isEmpty ? "Starting…" : lastState,action:nil,keyEquivalent:"");state.isEnabled=false;m.addItem(state)
        m.addItem(.separator())
        let toggle=NSMenuItem(title:"Windows mode",action:#selector(toggleMode),keyEquivalent:"");toggle.target=self;toggle.state=enabled ? .on:.off;m.addItem(toggle)
        let access=NSMenuItem(title:"Accessibility permissions…",action:#selector(requestAccess),keyEquivalent:"");access.target=self;m.addItem(access)
        m.addItem(.separator())
        let quit=NSMenuItem(title:"Quit RGL Window Manager",action:#selector(quit),keyEquivalent:"");quit.target=self;m.addItem(quit)
        item.menu=m
    }
    @objc func requestAccess(){
        let opts=["AXTrustedCheckOptionPrompt":true] as CFDictionary
        _=AXIsProcessTrustedWithOptions(opts)
        if let u=URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"){NSWorkspace.shared.open(u)}
    }
    @objc func toggleMode(){enabled.toggle();pending=nil;swallowUp=false;refresh()}
    @objc func quit(){NSApp.terminate(nil)}
    func publish(_ state:String){
        if lastState != state {lastState=state;rebuildMenu()}
        // Status remains local to the menu bar.
    }
    func refresh(){
        guard enabled else{removeTap();publish("Paused");return}
        guard AXIsProcessTrusted() else{removeTap();publish("Waiting for Accessibility");return}
        if tap==nil {
            let mask=(CGEventMask(1)<<CGEventType.leftMouseDown.rawValue)|(CGEventMask(1)<<CGEventType.leftMouseUp.rawValue)
            tap=CGEvent.tapCreate(tap:.cgSessionEventTap,place:.headInsertEventTap,options:.defaultTap,eventsOfInterest:mask,callback:{(_,type,event,info) in
                guard let info=info else{return Unmanaged.passUnretained(event)}
                return Unmanaged<Manager>.fromOpaque(info).takeUnretainedValue().handle(type,event)
            },userInfo:Unmanaged.passUnretained(self).toOpaque())
            if let t=tap {
                source=CFMachPortCreateRunLoopSource(kCFAllocatorDefault,t,0)
                if let s=source {CFRunLoopAddSource(CFRunLoopGetMain(),s,.commonModes)}
                CGEvent.tapEnable(tap:t,enable:true)
            }
        }
        if let t=tap,!CGEvent.tapIsEnabled(tap:t){CGEvent.tapEnable(tap:t,enable:true)}
        publish(tap != nil && CGEvent.tapIsEnabled(tap:tap!) ? "Active · Windows mode":"Mouse events unavailable")
    }
    func removeTap(){
        if let t=tap{CGEvent.tapEnable(tap:t,enable:false);CFMachPortInvalidate(t)}
        if let s=source{CFRunLoopRemoveSource(CFRunLoopGetMain(),s,.commonModes)}
        tap=nil;source=nil;pending=nil;swallowUp=false
    }
    func locate(_ p:CGPoint)->Hit? {
        // Only standard title-bar traffic lights in the active app are handled.
        var v:AXUIElement?
        guard AXUIElementCopyElementAtPosition(system,Float(p.x),Float(p.y),&v) == .success,var button=v else{return nil}
        var kind=""
        for _ in 0..<4 {
            let sub=string(button,"AXSubrole") ?? ""
            if sub=="AXCloseButton"{kind="close";break}
            if sub=="AXZoomButton" || sub=="AXFullScreenButton"{kind="zoom";break}
            guard let parent=element(button,"AXParent") else{return nil};button=parent
        }
        guard !kind.isEmpty,let bf=frame(button),bf.insetBy(dx:-1,dy:-1).contains(p),bool(button,"AXEnabled") != false else{return nil}
        var pid:pid_t=0
        guard AXUIElementGetPid(button,&pid) == .success,pid != ProcessInfo.processInfo.processIdentifier,
              let a=NSRunningApplication(processIdentifier:pid),a.activationPolicy == .regular,
              NSWorkspace.shared.frontmostApplication?.processIdentifier==pid else{return nil}
        let app=AXUIElementCreateApplication(pid);AXUIElementSetMessagingTimeout(app,0.12)
        var w=element(button,"AXWindow") ?? element(button,"AXParent")
        for _ in 0..<4 {guard let x=w else{return nil};if string(x,"AXRole")=="AXWindow"{break};w=element(x,"AXParent")}
        guard let window=w,string(window,"AXRole")=="AXWindow",string(window,"AXSubrole")=="AXStandardWindow",bool(window,"AXModal") != true else{return nil}
        if let sheets=attribute(window,"AXSheets") as? [AXUIElement],!sheets.isEmpty{return nil}
        if protectedIdentity(a.bundleIdentifier ?? "",a.localizedName ?? ""){return nil}
        if kind=="close"{
            if a.bundleIdentifier=="com.apple.Safari",!NSRunningApplication.runningApplications(withBundleIdentifier:"com.obsproject.obs-studio").isEmpty{return nil}
            guard let windows=attribute(app,"AXWindows") as? [AXUIElement],windows.count==1,CFEqual(windows[0],window) else{return nil}
        }else{
            guard bool(window,"AXFullScreen") != true,settable(window,"AXPosition"),settable(window,"AXSize"),frame(window) != nil else{return nil}
        }
        return Hit(kind:kind,button:button,window:window,app:app,pid:pid,buttonFrame:bf)
    }
    func handle(_ type:CGEventType,_ event:CGEvent)->Unmanaged<CGEvent>?{
        let pass=Unmanaged.passUnretained(event)
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {pending=nil;swallowUp=false;if let t=tap{CGEvent.tapEnable(tap:t,enable:true)};return pass}
        if type == .leftMouseDown {
            pending=nil;swallowUp=false
            guard enabled,event.getIntegerValueField(.mouseEventClickState)==1,
                  event.flags.intersection([.maskAlternate,.maskCommand,.maskControl,.maskShift]).isEmpty else{return pass}
            pending=locate(event.location)
            if pending?.kind=="zoom"{swallowUp=true;return nil}
        }
        if type == .leftMouseUp {
            let hit=pending,swallow=swallowUp;pending=nil;swallowUp=false
            if let h=hit,h.buttonFrame.insetBy(dx:-2,dy:-2).contains(event.location) {
                if h.kind=="zoom" {DispatchQueue.main.async{[weak self] in self?.maximize(h)}}
                else {DispatchQueue.main.asyncAfter(deadline:.now()+0.55){[weak self] in self?.quitIfClosed(h,attempt:0)}}
            }
            if swallow{return nil}
        }
        return pass
    }
    func quitIfClosed(_ h:Hit,attempt:Int){
        guard enabled,let app=NSRunningApplication(processIdentifier:h.pid),!app.isTerminated,app.activationPolicy == .regular,!protectedIdentity(app.bundleIdentifier ?? "",app.localizedName ?? "") else{return}
        if app.bundleIdentifier=="com.apple.Safari",!NSRunningApplication.runningApplications(withBundleIdentifier:"com.obsproject.obs-studio").isEmpty{return}
        guard let windows=attribute(h.app,"AXWindows") as? [AXUIElement] else{return}
        if windows.isEmpty {
            // A normal quit lets the application handle document saving and background work.
            if app.terminate(){closeCount+=1;publish(lastState)}
        }else if attempt<2,windows.count==1,CFEqual(windows[0],h.window),bool(h.window,"AXModal") != true,
                 (attribute(h.window,"AXSheets") as? [AXUIElement] ?? []).isEmpty {
            DispatchQueue.main.asyncAfter(deadline:.now()+0.4){[weak self] in self?.quitIfClosed(h,attempt:attempt+1)}
        }
    }
    func maximize(_ h:Hit){
        guard enabled,let now=frame(h.window),let primary=NSScreen.screens.first else{return}
        let center=CGPoint(x:now.midX,y:primary.frame.maxY-now.midY)
        let screen=NSScreen.screens.first{$0.frame.contains(center)} ?? NSScreen.main ?? primary
        let target=quartzVisible(screen.visibleFrame,primaryTop:primary.frame.maxY)
        saved.removeAll{NSRunningApplication(processIdentifier:$0.pid)==nil}
        if let i=saved.firstIndex(where:{$0.pid==h.pid && CFEqual($0.window,h.window)}){
            let s=saved.remove(at:i)
            if closeEnough(now,s.maximized){if setFrame(h.window,s.original){maxCount+=1;publish(lastState)};return}
        }
        if closeEnough(now,target){return}
        if setFrame(h.window,target){
            saved.append(SavedFrame(window:h.window,pid:h.pid,original:now,maximized:frame(h.window) ?? target))
            if saved.count>40{saved.removeFirst(saved.count-40)}
            maxCount+=1;publish(lastState)
        }
    }
    func applicationWillTerminate(_ n:Notification){timer?.invalidate();removeTap()}
}
if CommandLine.arguments.contains("--self-test"){
    precondition(protectedIdentity("com.apple.finder","Finder"))
    precondition(protectedIdentity("com.obsproject.obs-studio","OBS"))
    precondition(protectedIdentity("lab.rgl.system-monitor.native","RGL System Monitor"))
    precondition(!protectedIdentity("com.apple.TextEdit","TextEdit"))
    precondition(quartzVisible(CGRect(x:0,y:55,width:1710,height:1019),primaryTop:1100)==CGRect(x:0,y:26,width:1710,height:1019))
    precondition(closeEnough(CGRect(x:1,y:2,width:100,height:100),CGRect(x:2,y:3,width:101,height:101)))
    print("PASS protection list, window geometry and frame tolerance")
    exit(0)
}
let app=NSApplication.shared;let manager=Manager();app.delegate=manager;app.setActivationPolicy(.accessory);app.run()
