Imports System.Windows.Media.Effects
Imports System.Windows.Shapes

'只给背景与短时交互添加效果；不在文字上模糊，不创建常驻计时器或渲染事件。
Friend Module ModVisualExperience
    Public Sub ApplyVisualExperience()
        If FrmMain Is Nothing Then Return
        RunInUi(Sub() ConfigureGlass(FrmMain.GlassBackdrop, FrmMain.ImgBack, Settings.Get(Of Boolean)("UiFrostedGlass")))
    End Sub

    Public Sub ConfigureGlass(Layer As Border, Background As Visual, Enabled As Boolean)
        Layer.Child = Nothing
        Layer.Visibility = If(Enabled AndAlso Not SystemParameters.HighContrast, Visibility.Visible, Visibility.Collapsed)
        If Layer.Visibility <> Visibility.Visible Then Return
        Dim Surface As New Grid()
        Dim BackgroundPanel = TryCast(Background, Panel)
        Dim HasImage = BackgroundPanel Is Nothing OrElse
            (BackgroundPanel.Visibility = Visibility.Visible AndAlso (BackgroundPanel.Background IsNot Nothing OrElse BackgroundPanel.Children.Count > 0))
        If HasImage AndAlso (RenderCapability.Tier >> 16) >= 2 Then
            Dim Frost As New Rectangle With {.Fill = New VisualBrush(Background) With {.Stretch = Stretch.Fill}, .IsHitTestVisible = False}
            Dim Blur As New BlurEffect With {.Radius = 12, .RenderingBias = RenderingBias.Performance}
            Blur.Freeze() : Frost.Effect = Blur
            Surface.Children.Add(Frost)
        End If
        Surface.Children.Add(New Border With {.Background = New SolidColorBrush(Color.FromArgb(194, 234, 245, 255)),
            .BorderBrush = New SolidColorBrush(Color.FromArgb(150, 255, 255, 255)), .BorderThickness = New Thickness(0, 1, 0, 0)})
        Layer.Child = Surface
    End Sub

End Module
