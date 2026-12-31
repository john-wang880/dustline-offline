package {
    import dust.*;
    import flash.display.*;
    import flash.display3D.*;
    import flash.events.*;
    import flash.geom.*;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.getTimer;

    [SWF(width="1280",height="720",frameRate="60",backgroundColor="#071421")]
    public final class Main extends Sprite {
        private var context:Context3D,bank:Archive=new Archive();
        private var local:LocalConsole=new LocalConsole();
        private var cfg:Settings,ctl:Controls,bus:AudioBus,background:Ink,menu:Front;
        private var hud:BattleHUD,level:Levels,actors:Actors,hands:Hands,rig:FirstPerson;
        private var game:Match,common:ByteArray;
        private var state:String="load",last:int=0,index:int=-1,flags:Object;
        private var startAt:int,frames:int=0,sim:Number=0,loading:String="";
        private var initialized:Boolean=false;
        private var staticImage:Boolean=false;
        public function Main() {
            if (!stage) addEventListener(Event.ADDED_TO_STAGE,boot);else boot(null);
        }
        private function boot(e:Event):void {
            removeEventListener(Event.ADDED_TO_STAGE,boot);
            flags=loaderInfo.parameters;
            stage.scaleMode=StageScaleMode.SHOW_ALL;
            stage.stageFocusRect=false;
            Art.fonts();
            cfg=new Settings(true,flags.stable=="1");ctl=new Controls(stage);bus=new AudioBus(cfg);
            ctl.nativeWrap=flags.wrap=="1";
            background=new Ink(ctl);addChild(background);loadingScreen("STAGE 3D",0);
            var s:Stage3D=stage.stage3Ds[0];
            s.addEventListener(ErrorEvent.ERROR,error);
            s.addEventListener(Event.CONTEXT3D_CREATE,created);
            s.requestContext3D(Context3DRenderMode.AUTO,Context3DProfile.BASELINE);
            stage.addEventListener(Event.RESIZE,resize);
            stage.addEventListener(FullScreenEvent.FULL_SCREEN,resize);
        }
        private function resize(e:Event):void {if (ctl) ctl.losePointer();if(menu)menu.refresh();}
        private function error(e:ErrorEvent):void {loadingScreen("Stage3D 初始化失败    请使用兼容启动",0);}
        private function created(e:Event):void {
            context=stage.stage3Ds[0].context3D;
            context.configureBackBuffer(1280,720,0,true);
            if (initialized) {
                if (hands) hands.dispose();
                if (actors) actors.dispose();
                if (level) level.dispose();
                index=-1;game=null;common=null;hands=null;actors=null;level=null;
                state="load";ctl.capture(false);menu.visible=hud.visible=false;
                bank=new Archive();
            }
            bank.report=progress;
            bank.load(["kit.json","finish.dat","common.dat","actors.dat"],ready);
        }
        private function progress(file:String,remain:int):void {
            if (remain<0) {loadingScreen("缺少文件    data/"+file+"    请完整解压",0);return;}
            if (state=="load") loadingScreen("装备与场景    "+file,(8-remain)/9);
        }
        private function loadingScreen(text:String,ratio:Number):void {
            background.begin();
            background.box(0,0,1280,720,0x081725);
            background.shade(0,0,1280,720,0x17364c,0x040b14,.9,.7,.82);
            background.logo(494,284,1.36,Ink.GOLD);
            background.label("赤砂防线",574,269,49,Ink.WHITE,"left",364,1,false,3,true);
            background.label("D U S T L I N E      /      "+Settings.VERSION.split("").join(" "),640,352,16,Ink.GOLD,"center");
            background.box(417,437,446,4,Ink.EDGE);background.box(417,437,446*ratio,4,Ink.GOLD);
            background.label(text,640,465,16,Ink.FROST,"center",800);
            background.end();
        }
        private function ready():void {
            cfg.validate(bank);
            if (!initialized) {
                menu=new Front(ctl,cfg,bank,bus,local);
                hud=new BattleHUD(ctl);
                addChild(hud);addChild(menu);
            }
            actors=new Actors(context,bank.unpack("actors.dat"));
            hands=new Hands(context,bank);
            common=bank.unpack("common.dat");
            rig=new FirstPerson(context,hands,actors);
            initialized=true;
            if (flags.mode!=null) {
                cfg.mode=int(flags.mode);cfg.map=int(flags.map);cfg.side=int(flags.side);
                cfg.validate(bank);
                startGame();
            } else switchTo("lobby");
            startAt=last=getTimer();
            addEventListener(Event.ENTER_FRAME,update);
            trace("READY","Dustline "+Settings.VERSION,bank.ids[0].length,bank.ids[1].length,bank.ids[2].length,bank.ids[3].length);
        }
        private function switchTo(page:String):void {
            if (page=="start") {cfg.save();startGame();return;}
            if (page=="exit") {ctl.capture(false);fscommand("quit");return;}
            if (page=="lobby") {bus.clear();game=null;cfg.save();}
            if (page=="bag" && game && (game.me.hero || game.me.infected || !game.me.active)) return;
            if (game && page!="play") game.arms.disarm();
            var prior:String=state;
            state=page;
            ctl.capture(page=="play");ctl.clear();sim=0;
            background.visible=false;
            hud.visible=page=="play";
            menu.visible=page!="play";
            if (page!="play") menu.open(page,game,prior);
            staticImage=false;
            last=getTimer();
            trace("STATE",state);
        }
        private function startGame():void {
            state="load";ctl.capture(false);ctl.clear();hud.visible=menu.visible=false;
            bus.clear();
            loadingScreen(Settings.TITLES[cfg.map]+"    /    "+Settings.MODES[cfg.mode],.75);
            if (index==cfg.map && level) {enter();return;}
            if (level) {level.dispose();level=null;}
            loading=Settings.MAPS[cfg.map]+".dat";
            bank.load([loading],enter);
        }
        private function enter():void {
            if (!level) {level=new Levels(context,bank.unpack(loading),common);index=cfg.map;}
            game=new Match(level,cfg,bank,bus,ctl,uint(flags.seed),local);
            for each (var id:String in cfg.kit) hands.warm(id);
            switchTo("play");
            trace("MATCH",level.id,cfg.mode,cfg.count);
        }
        private function update(e:Event):void {
            var now:int=getTimer();
            var dt:Number=Math.max(0,Math.min(.15,(now-last)*.001));
            last=now;
            if (state=="load") return;
            if (state!="play") {
                var change:String=menu.render(dt);
                if (state=="inspect") {
                    context.clear(.06,.115,.164);
                    menu.viewer.draw(hands);
                    context.present();
                } else if (game && !staticImage) {renderWorld();staticImage=true;}
                ctl.endFrame();
                if (change) {bus.play("select",.38);switchTo(change);}
                return;
            }
            if (ctl.taps[27] || ctl.focusLost) {switchTo(game.complete?"lobby":"pause");return;}
            if (ctl.taps[114] && !game.complete && game.over<=0) {switchTo("console");return;}
            if (ctl.taps[113] && !game.complete && game.over<=0) {switchTo("options");return;}
            var adjust:int=(ctl.taps[187] || ctl.taps[107] ? 1 : 0)-(ctl.taps[189] || ctl.taps[109] ? 1 : 0);
            if (adjust && !game.complete) {
                var sight:Boolean=game.arms.aimed;
                if (sight) cfg.scope=Settings.speed(cfg.scope+adjust*.05);
                else cfg.sensitivity=Settings.speed(cfg.sensitivity+adjust*.05);
                game.hint((sight ? "开镜倍率    " : "鼠标灵敏度    ")+(sight?cfg.scope:cfg.sensitivity).toFixed(2)+"×");
                cfg.save();
            }
            if (!local.flying && ctl.taps[66] && game.me.active && !game.me.hero && !game.me.infected && game.over<=0) {
                switchTo("bag");return;
            }
            if (game.complete && ctl.taps[13]) {switchTo("lobby");return;}
            sim+=dt;
            while (sim>=1/60) {
                game.step(1/60);
                ctl.endFrame();
                sim-=1/60;
            }
            renderWorld();
            hud.draw(game,hands);
            if (flags.log && frames++%25==0) trace("TICK",now,frames,game.elapsed,game.me.body.x,game.me.body.y,game.me.body.z,game.arms.code,game.arms.action,game.cam.yaw,game.cam.pitch,game.lastHit,game.mutants,game.humans);
        }
        private function renderWorld():void {
            var l:Lens=game.cam.view();
            context.clear(.38,.49,.56);
            level.draw(l.vp,l.eye,game.clock,cfg.highDetail);
            actors.draw(l.vp,game.clock,game.drawItems(),cfg.highDetail,cfg.effects);
            if (game.arms.projectiles.length) hands.flights(l.vp,game.arms.projectiles);
            actors.traces(game,l);
            hands.ejections(l,game.brass);
            if (!local.flying) rig.draw(game);
            context.present();
        }
    }
}
