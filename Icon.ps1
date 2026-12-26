using namespace System.Windows.Media
using namespace System.Windows.Media.Imaging
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationCore,WindowsBase
[xml]$svg=Get-Content -LiteralPath "$PSScriptRoot/Icon.svg" -Raw
foreach($size in 512,32) {
    $visual=[DrawingVisual]::new()
    $ctx=$visual.RenderOpen()
    $ctx.PushTransform([ScaleTransform]::new($size/32,$size/32))
    $ctx.DrawRoundedRectangle([Brush]$svg.svg.rect.fill,$null,[Windows.Rect]::new(0,0,32,32),7,7)
    foreach ($path in $svg.svg.path) {
        $fill=$null
        $pen=$null
        if ($path.fill -ne 'none') { $fill=[Brush]$path.fill }
        if ($path.stroke) {
            $pen=[Pen]::new([Brush]$path.stroke,[double]$path.'stroke-width')
            $pen.StartLineCap=$pen.EndLineCap=[PenLineCap]::Round
            $pen.LineJoin=[PenLineJoin]::Round
        }
        $ctx.DrawGeometry($fill,$pen,[Geometry]::Parse($path.d))
    }
    $ctx.Pop()
    $ctx.Close()
    $bitmap=[RenderTargetBitmap]::new($size,$size,96,96,[PixelFormats]::Pbgra32)
    $bitmap.Render($visual)
    $encoder=[PngBitmapEncoder]::new()
    $encoder.Frames.Add([BitmapFrame]::Create($bitmap))
    $stream=[IO.File]::Create("$PSScriptRoot/Icon-$size.png")
    try { $encoder.Save($stream) } finally { $stream.Dispose() }
}
