unit FF2P.Fmx.PluginViewerForm;

interface

uses
  System.SysUtils,
  System.UITypes,
  FMX.Forms,
  FF2P.Presentation.Language,
  FF2P.Windows.PluginHost;

type
  TPluginViewerForm = class(TForm)
    procedure PluginViewerShow(Sender: TObject);
    procedure PluginViewerClose(Sender: TObject; var Action: TCloseAction);
  private
    FPlugin: TWLXPlugin;
    FFileName: string;
    FPluginView: NativeUInt;
    FLoaded: Boolean;
  public
    function Attach(const APlugin: TWLXPlugin; const AFileName: string;
      const ACaption: string): Boolean;
  end;

implementation

uses
  FMX.Platform,
  FMX.Platform.Win,
  FF2P.Presentation.Skin;

{$R *.fmx}

function TPluginViewerForm.Attach(const APlugin: TWLXPlugin; const AFileName: string;
  const ACaption: string): Boolean;
begin
  FPlugin := APlugin;
  FFileName := AFileName;
  Caption := ACaption;
  Result := Assigned(FPlugin);
end;

procedure TPluginViewerForm.PluginViewerShow(Sender: TObject);
begin
  if FLoaded or not Assigned(FPlugin) then
    Exit;
  FLoaded := True;
  FPluginView := FPlugin.LoadView(WindowHandleToPlatform(Handle).Wnd,
    FFileName, 0);
end;

procedure TPluginViewerForm.PluginViewerClose(Sender: TObject;
  var Action: TCloseAction);
begin
  if Assigned(FPlugin) and (FPluginView <> 0) then
  begin
    FPlugin.CloseView(FPluginView);
    FPluginView := 0;
  end;
end;

end.
