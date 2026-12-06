# ============================================================
#  WinGet Mass Installer Tool
#  Run with:  irm https://raw.githubusercontent.com/Forsetinn/Winget-MassInstaller/refs/heads/main/Winget-MassInstaller.ps1 | iex
#  Or just:   .\WingetInstaller.ps1
#  Build .exe
#  Install-Module ps2exe -Scope CurrentUse
#  Invoke-PS2EXE `
#   -InputFile  "C:\PATH\Winget-MassInstaller.ps1" `
#   -OutputFile "C:\PATH\Winget-MassInstaller.exe" `
#   -NoConsole `
#   -Title      "WinGet Mass Installer" `
#   -Version    "1.0.0"
# ============================================================

Add-Type -Name ConsoleWindow -Namespace Native -MemberDefinition '
    [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
    [DllImport("kernel32.dll")] public static extern bool FreeConsole();
'

if ([Native.ConsoleWindow]::GetConsoleWindow() -ne [IntPtr]::Zero) {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $OutputEncoding = [System.Text.Encoding]::UTF8

    Clear-Host
    Write-Host ""
    Write-Host " __        __         ____      _    " -ForegroundColor Cyan
    Write-Host " \ \      / (_)_ __  / ___|  __| |_  " -ForegroundColor Cyan
    Write-Host "  \ \ /\ / /| | '_ \| |  _ / _ \ __|" -ForegroundColor Cyan
    Write-Host "   \ V  V / | | | | | |_| |  __/ |_ " -ForegroundColor Cyan
    Write-Host "    \_/\_/  |_|_| |_|\____|\___|\__|" -ForegroundColor Cyan
    Write-Host ""
    Write-Host " __  __               ___           _        _ _           " -ForegroundColor Blue
    Write-Host "|  \/  | __ _ ___ ___|_ _|_ __  ___| |_ __ _| | | ___ _ __ " -ForegroundColor Blue
    Write-Host "| |\/| |/ _`` / __/ __|| || '_ \/ __| __/ _`` | | |/ _ \ '__|" -ForegroundColor Blue
    Write-Host "| |  | | (_| \__ \__ \| || | | \__ \ || (_| | | |  __/ |   " -ForegroundColor Blue
    Write-Host "|_|  |_|\__,_|___/___/|___|_| |_|___/\__\__,_|_|_|\___|_|  " -ForegroundColor Blue
    Write-Host ""
    Write-Host "  Bulk-install your favourite apps in one click using WinGet." -ForegroundColor Gray
    Write-Host "  Pick apps from the list, hit Install, and let it roll."      -ForegroundColor Gray
    Write-Host ""
    Write-Host "  This window can be safely closed." -ForegroundColor DarkGray
    Write-Host ""

    $null = [Native.ConsoleWindow]::FreeConsole()
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms

# Define MINMAXINFO struct for proper maximize handling
Add-Type @"
using System;
using System.Runtime.InteropServices;

[StructLayout(LayoutKind.Sequential)]
public struct MINMAXINFO {
    public int ptReserved_x;
    public int ptReserved_y;
    public int ptMaxSize_x;
    public int ptMaxSize_y;
    public int ptMaxPosition_x;
    public int ptMaxPosition_y;
    public int ptMinTrackSize_x;
    public int ptMinTrackSize_y;
    public int ptMaxTrackSize_x;
    public int ptMaxTrackSize_y;
}
"@

# ── XAML UI Definition ───────────────────────────────────────
[xml]$xaml = @"
<Window
    xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
    Title="WinGet Mass Installer"
    Width="960" Height="680"
    MinWidth="780" MinHeight="520"
    WindowStartupLocation="CenterScreen"
    WindowStyle="None"
    ResizeMode="CanResize"
    Background="#0d1117"
    Foreground="#c9d1d9"
    FontFamily="Segoe UI"
    FontSize="13">

    <WindowChrome.WindowChrome>
        <WindowChrome CaptionHeight="0"
                      ResizeBorderThickness="6"
                      GlassFrameThickness="0"
                      CornerRadius="0"/>
    </WindowChrome.WindowChrome>

    <Window.Resources>
        <!-- Accent color -->
        <SolidColorBrush x:Key="AccentBrush" Color="#58a6ff"/>
        <SolidColorBrush x:Key="AccentHoverBrush" Color="#79c0ff"/>
        <SolidColorBrush x:Key="SurfaceBrush" Color="#161b22"/>
        <SolidColorBrush x:Key="BorderBrush" Color="#30363d"/>
        <SolidColorBrush x:Key="DangerBrush" Color="#f85149"/>
        <SolidColorBrush x:Key="SuccessBrush" Color="#3fb950"/>
        <SolidColorBrush x:Key="WarningBrush" Color="#d29922"/>
        <SolidColorBrush x:Key="MutedText" Color="#8b949e"/>

        <!-- Button Style -->
        <Style x:Key="PrimaryBtn" TargetType="Button">
            <Setter Property="Background" Value="{StaticResource AccentBrush}"/>
            <Setter Property="Foreground" Value="#ffffff"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Padding" Value="16,8"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border Background="{TemplateBinding Background}"
                                CornerRadius="6"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Background" Value="{StaticResource AccentHoverBrush}"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter Property="Opacity" Value="0.4"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="DangerBtn" TargetType="Button" BasedOn="{StaticResource PrimaryBtn}">
            <Setter Property="Background" Value="{StaticResource DangerBrush}"/>
        </Style>

        <Style x:Key="SecondaryBtn" TargetType="Button" BasedOn="{StaticResource PrimaryBtn}">
            <Setter Property="Background" Value="{StaticResource BorderBrush}"/>
        </Style>

        <!-- TextBox Style -->
        <Style TargetType="TextBox">
            <Setter Property="Background" Value="#0d1117"/>
            <Setter Property="Foreground" Value="#c9d1d9"/>
            <Setter Property="BorderBrush" Value="{StaticResource BorderBrush}"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="10,0"/>
            <Setter Property="VerticalContentAlignment" Value="Center"/>
            <Setter Property="CaretBrush" Value="#c9d1d9"/>
        </Style>

        <!-- CheckBox Style (custom dark) -->
        <Style TargetType="CheckBox">
            <Setter Property="Foreground" Value="#c9d1d9"/>
            <Setter Property="VerticalContentAlignment" Value="Center"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="CheckBox">
                        <Grid Background="Transparent">
                            <Border x:Name="box" Width="18" Height="18"
                                    CornerRadius="4"
                                    Background="#0d1117"
                                    BorderBrush="#30363d"
                                    BorderThickness="1.5"
                                    HorizontalAlignment="Center" VerticalAlignment="Center">
                                <Path x:Name="check"
                                      Data="M3,7 L7,11 L13,3"
                                      Stroke="#58a6ff" StrokeThickness="2"
                                      StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"
                                      Stretch="Uniform"
                                      Width="10" Height="10"
                                      HorizontalAlignment="Center" VerticalAlignment="Center"
                                      Visibility="Collapsed"/>
                            </Border>
                        </Grid>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="box" Property="Background" Value="#1f6feb"/>
                                <Setter TargetName="box" Property="BorderBrush" Value="#58a6ff"/>
                                <Setter TargetName="check" Property="Visibility" Value="Visible"/>
                                <Setter TargetName="check" Property="Stroke" Value="#ffffff"/>
                            </Trigger>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="box" Property="BorderBrush" Value="#58a6ff"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Column resize gripper thumb -->
        <Style x:Key="ColumnGripper" TargetType="Thumb">
            <Setter Property="Width" Value="8"/>
            <Setter Property="Cursor" Value="SizeWE"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Thumb">
                        <Border Background="Transparent">
                            <Rectangle Width="1" Fill="#484f58" HorizontalAlignment="Center"/>
                        </Border>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- GridView Column Header (dark themed) -->
        <Style TargetType="GridViewColumnHeader">
            <Setter Property="Background" Value="#1c2128"/>
            <Setter Property="Foreground" Value="#8b949e"/>
            <Setter Property="BorderBrush" Value="#30363d"/>
            <Setter Property="BorderThickness" Value="0,0,0,1"/>
            <Setter Property="Padding" Value="10,8"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="HorizontalContentAlignment" Value="Left"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="GridViewColumnHeader">
                        <Grid>
                            <Border x:Name="HeaderBorder"
                                    Background="{TemplateBinding Background}"
                                    BorderBrush="{TemplateBinding BorderBrush}"
                                    BorderThickness="{TemplateBinding BorderThickness}"
                                    Padding="{TemplateBinding Padding}">
                                <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}"
                                                  VerticalAlignment="Center"/>
                            </Border>
                            <Thumb x:Name="PART_HeaderGripper"
                                   HorizontalAlignment="Right"
                                   Style="{StaticResource ColumnGripper}"/>
                        </Grid>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="HeaderBorder" Property="Background" Value="#21262d"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- ComboBox dark style -->
        <Style TargetType="ComboBox">
            <Setter Property="Foreground" Value="#c9d1d9"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ComboBox">
                        <Grid>
                            <ToggleButton x:Name="ToggleButton"
                                          Focusable="False"
                                          IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}"
                                          ClickMode="Press">
                                <ToggleButton.Template>
                                    <ControlTemplate TargetType="ToggleButton">
                                        <Border x:Name="Border"
                                                Background="#0d1117"
                                                BorderBrush="#30363d"
                                                BorderThickness="1"
                                                CornerRadius="6"
                                                Padding="10,7,28,7">
                                            <Grid>
                                                <ContentPresenter/>
                                                <Path x:Name="Arrow"
                                                      Data="M0,0 L4,4 L8,0"
                                                      Stroke="#8b949e" StrokeThickness="1.5"
                                                      HorizontalAlignment="Right"
                                                      VerticalAlignment="Center"
                                                      Margin="0,1,2,0"/>
                                            </Grid>
                                        </Border>
                                        <ControlTemplate.Triggers>
                                            <Trigger Property="IsMouseOver" Value="True">
                                                <Setter TargetName="Border" Property="BorderBrush" Value="#58a6ff"/>
                                            </Trigger>
                                        </ControlTemplate.Triggers>
                                    </ControlTemplate>
                                </ToggleButton.Template>
                            </ToggleButton>
                            <ContentPresenter x:Name="ContentSite"
                                              IsHitTestVisible="False"
                                              Content="{TemplateBinding SelectionBoxItem}"
                                              ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}"
                                              Margin="10,7,28,7"
                                              VerticalAlignment="Center"
                                              HorizontalAlignment="Left"/>
                            <Popup x:Name="PART_Popup"
                                   Placement="Bottom"
                                   IsOpen="{TemplateBinding IsDropDownOpen}"
                                   AllowsTransparency="True"
                                   Focusable="False"
                                   PopupAnimation="Slide">
                                <Border Background="#1c2128"
                                        BorderBrush="#30363d"
                                        BorderThickness="1"
                                        CornerRadius="6"
                                        Margin="0,4,0,0"
                                        Padding="4"
                                        MinWidth="{TemplateBinding ActualWidth}"
                                        MaxHeight="200">
                                    <ScrollViewer>
                                        <StackPanel IsItemsHost="True"/>
                                    </ScrollViewer>
                                </Border>
                            </Popup>
                        </Grid>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- ComboBoxItem dark style -->
        <Style TargetType="ComboBoxItem">
            <Setter Property="Foreground" Value="#c9d1d9"/>
            <Setter Property="Padding" Value="10,6"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ComboBoxItem">
                        <Border x:Name="Bd"
                                Background="Transparent"
                                CornerRadius="4"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsHighlighted" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#30363d"/>
                            </Trigger>
                            <Trigger Property="IsSelected" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#1f6feb"/>
                                <Setter Property="Foreground" Value="#ffffff"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- ListView item row style -->
        <Style TargetType="ListViewItem">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Foreground" Value="#c9d1d9"/>
            <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Focusable" Value="False"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ListViewItem">
                        <Border x:Name="Bd"
                                Background="Transparent"
                                BorderBrush="#21262d"
                                BorderThickness="0,0,0,1"
                                Padding="0,5"
                                SnapsToDevicePixels="True">
                            <GridViewRowPresenter VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#1c2128"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
        <!-- Scrollbar dark theme -->
        <!-- Scrollbar building blocks -->
        <Style x:Key="ScrollThumb" TargetType="Thumb">
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Thumb">
                        <Border x:Name="ThumbBd"
                                Background="#30363d"
                                CornerRadius="4"
                                Margin="1,0"/>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="ThumbBd" Property="Background" Value="#484f58"/>
                            </Trigger>
                            <Trigger Property="IsDragging" Value="True">
                                <Setter TargetName="ThumbBd" Property="Background" Value="#58a6ff"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="DarkRepeatButton" TargetType="RepeatButton">
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="RepeatButton">
                        <Border Background="Transparent"/>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <ControlTemplate x:Key="VerticalScrollBar" TargetType="ScrollBar">
            <Border Background="Transparent" Width="8">
                <Track x:Name="PART_Track" IsDirectionReversed="True">
                    <Track.DecreaseRepeatButton>
                        <RepeatButton Style="{StaticResource DarkRepeatButton}" Command="ScrollBar.PageUpCommand"/>
                    </Track.DecreaseRepeatButton>
                    <Track.Thumb>
                        <Thumb Style="{StaticResource ScrollThumb}"/>
                    </Track.Thumb>
                    <Track.IncreaseRepeatButton>
                        <RepeatButton Style="{StaticResource DarkRepeatButton}" Command="ScrollBar.PageDownCommand"/>
                    </Track.IncreaseRepeatButton>
                </Track>
            </Border>
        </ControlTemplate>

        <ControlTemplate x:Key="HorizontalScrollBar" TargetType="ScrollBar">
            <Border Background="Transparent" Height="8">
                <Track x:Name="PART_Track" IsDirectionReversed="False">
                    <Track.DecreaseRepeatButton>
                        <RepeatButton Style="{StaticResource DarkRepeatButton}" Command="ScrollBar.PageLeftCommand"/>
                    </Track.DecreaseRepeatButton>
                    <Track.Thumb>
                        <Thumb Style="{StaticResource ScrollThumb}"/>
                    </Track.Thumb>
                    <Track.IncreaseRepeatButton>
                        <RepeatButton Style="{StaticResource DarkRepeatButton}" Command="ScrollBar.PageRightCommand"/>
                    </Track.IncreaseRepeatButton>
                </Track>
            </Border>
        </ControlTemplate>

        <!-- Apply custom templates globally -->
        <Style TargetType="ScrollBar">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Width" Value="8"/>
            <Setter Property="MinWidth" Value="8"/>
            <Setter Property="Template" Value="{StaticResource VerticalScrollBar}"/>
            <Style.Triggers>
                <Trigger Property="Orientation" Value="Horizontal">
                    <Setter Property="Height" Value="8"/>
                    <Setter Property="MinHeight" Value="8"/>
                    <Setter Property="Width" Value="Auto"/>
                    <Setter Property="Template" Value="{StaticResource HorizontalScrollBar}"/>
                </Trigger>
            </Style.Triggers>
        </Style>

        <Style TargetType="ScrollViewer">
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ScrollViewer">
                        <Grid>
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="Auto"/>
                            </Grid.ColumnDefinitions>
                            <Grid.RowDefinitions>
                                <RowDefinition Height="*"/>
                                <RowDefinition Height="Auto"/>
                            </Grid.RowDefinitions>
                            <ScrollContentPresenter Grid.Column="0" Grid.Row="0"
                                                     CanContentScroll="{TemplateBinding CanContentScroll}"/>
                            <ScrollBar x:Name="PART_VerticalScrollBar"
                                       Grid.Column="1" Grid.Row="0"
                                       Value="{TemplateBinding VerticalOffset}"
                                       Maximum="{TemplateBinding ScrollableHeight}"
                                       ViewportSize="{TemplateBinding ViewportHeight}"
                                       Visibility="{TemplateBinding ComputedVerticalScrollBarVisibility}"/>
                            <ScrollBar x:Name="PART_HorizontalScrollBar"
                                       Grid.Column="0" Grid.Row="1"
                                       Orientation="Horizontal"
                                       Value="{TemplateBinding HorizontalOffset}"
                                       Maximum="{TemplateBinding ScrollableWidth}"
                                       ViewportSize="{TemplateBinding ViewportWidth}"
                                       Visibility="{TemplateBinding ComputedHorizontalScrollBarVisibility}"/>
                        </Grid>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- Window control button style -->
        <Style x:Key="WinBtn" TargetType="Button">
            <Setter Property="Width" Value="46"/>
            <Setter Property="Height" Value="34"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Foreground" Value="#8b949e"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="FontFamily" Value="Segoe MDL2 Assets"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#21262d"/>
                                <Setter Property="Foreground" Value="#c9d1d9"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="CloseBtn" TargetType="Button" BasedOn="{StaticResource WinBtn}">
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="Transparent">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#da3633"/>
                                <Setter Property="Foreground" Value="#ffffff"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- TabControl dark style -->
        <Style TargetType="TabControl">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Padding" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="TabControl">
                        <Grid>
                            <Grid.RowDefinitions>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="*"/>
                            </Grid.RowDefinitions>
                            <Border Grid.Row="0" BorderBrush="#21262d" BorderThickness="0,0,0,1" Margin="0,0,0,12">
                                <TabPanel IsItemsHost="True" Background="Transparent"/>
                            </Border>
                            <ContentPresenter Grid.Row="1" ContentSource="SelectedContent"/>
                        </Grid>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="TabItem">
            <Setter Property="Foreground" Value="#8b949e"/>
            <Setter Property="FontSize" Value="14"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="TabItem">
                        <Border x:Name="TabBd" Padding="16,8" Margin="0,0,4,0"
                                Background="Transparent"
                                BorderThickness="0,0,0,2"
                                BorderBrush="Transparent">
                            <ContentPresenter ContentSource="Header" HorizontalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsSelected" Value="True">
                                <Setter TargetName="TabBd" Property="BorderBrush" Value="#58a6ff"/>
                                <Setter Property="Foreground" Value="#c9d1d9"/>
                            </Trigger>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Foreground" Value="#c9d1d9"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Border x:Name="OuterBorder" BorderBrush="#30363d" BorderThickness="1">
        <Grid>
            <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
            </Grid.RowDefinitions>

            <!-- Custom Title Bar -->
            <Grid x:Name="TitleBar" Grid.Row="0" Background="#161b22" Height="38">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>

                <!-- Drag area + title -->
                <StackPanel Grid.Column="0" Orientation="Horizontal"
                            VerticalAlignment="Center" Margin="14,0,0,0">
                    <TextBlock Text="&#x1F4E6;" FontSize="14" VerticalAlignment="Center" Margin="0,0,8,0"/>
                    <TextBlock Text="WinGet Mass Installer" FontSize="12"
                               Foreground="#8b949e" VerticalAlignment="Center" FontWeight="SemiBold"/>
                </StackPanel>

                <!-- Window controls -->
                <StackPanel Grid.Column="1" Orientation="Horizontal">
                    <Button x:Name="MinBtn" Content="&#xE949;" Style="{StaticResource WinBtn}"/>
                    <Button x:Name="MaxBtn" Content="&#xE739;" Style="{StaticResource WinBtn}"/>
                    <Button x:Name="CloseWindowBtn" Content="&#xE106;" Style="{StaticResource CloseBtn}"/>
                </StackPanel>
            </Grid>

            <!-- Main Content -->
            <Grid Grid.Row="1" Margin="20,12,20,20">
                <TabControl>

                    <!-- ═══ INSTALL TAB ═══ -->
                    <TabItem Header="&#x1F4E6; Install">
                        <Grid Margin="0,4,0,0">
                            <Grid.RowDefinitions>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="*"/>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="Auto"/>
                            </Grid.RowDefinitions>

                            <!-- Search Bar -->
                            <Grid Grid.Row="0" Margin="0,0,0,10">
                                <Grid.ColumnDefinitions>
                                    <ColumnDefinition Width="*"/>
                                    <ColumnDefinition Width="Auto"/>
                                    <ColumnDefinition Width="Auto"/>
                                    <ColumnDefinition Width="Auto"/>
                                </Grid.ColumnDefinitions>
                                <TextBox x:Name="SearchBox" Grid.Column="0"
                                         ToolTip="Type a package name and press Enter or click Search"
                                         Margin="0,0,8,0"/>
                                <ComboBox x:Name="SourceCombo" Grid.Column="1" Width="120" Margin="0,0,8,0"
                                          SelectedIndex="0" VerticalContentAlignment="Center">
                                    <ComboBoxItem Content="winget"/>
                                    <ComboBoxItem Content="msstore"/>
                                    <ComboBoxItem Content="Both"/>
                                </ComboBox>
                                <Button x:Name="SearchBtn" Grid.Column="2" Content="&#x1F50D; Search"
                                        Style="{StaticResource PrimaryBtn}" Margin="0,0,8,0"/>
                                <Button x:Name="ClearBtn" Grid.Column="3" Content="Clear"
                                        Style="{StaticResource SecondaryBtn}"/>
                            </Grid>

                            <!-- Status -->
                            <StackPanel Grid.Row="1" Margin="0,0,0,6">
                                <TextBlock x:Name="StatusText"
                                           Foreground="{StaticResource MutedText}"
                                           Text="Ready — enter a search term above."/>
                                <Border x:Name="SearchLoadingBorder" Height="4" Margin="0,4,0,0"
                                        Background="#21262d" CornerRadius="2"
                                        Visibility="Collapsed" ClipToBounds="True">
                                    <Border x:Name="SearchLoadingFill" Background="#58a6ff" CornerRadius="2"
                                            Width="120" HorizontalAlignment="Left">
                                        <Border.RenderTransform>
                                            <TranslateTransform x:Name="SearchLoadingTransform" X="-120"/>
                                        </Border.RenderTransform>
                                    </Border>
                                </Border>
                            </StackPanel>

                            <!-- Search Results -->
                            <Border Grid.Row="2" Background="{StaticResource SurfaceBrush}"
                                    BorderBrush="{StaticResource BorderBrush}" BorderThickness="1"
                                    CornerRadius="8" Padding="2" Margin="0,0,0,10">
                                <ListView x:Name="ResultsList"
                                          Background="Transparent" BorderThickness="0"
                                          Foreground="#c9d1d9" FontSize="12.5"
                                          ScrollViewer.HorizontalScrollBarVisibility="Auto">
                                    <ListView.View>
                                        <GridView>
                                            <GridViewColumn Width="36">
                                                <GridViewColumn.CellTemplate>
                                                    <DataTemplate>
                                                        <CheckBox IsChecked="{Binding Selected}" Margin="4,0,0,0"/>
                                                    </DataTemplate>
                                                </GridViewColumn.CellTemplate>
                                            </GridViewColumn>
                                            <GridViewColumn Header="Name"    Width="220" DisplayMemberBinding="{Binding Name}"/>
                                            <GridViewColumn Header="ID"      Width="250" DisplayMemberBinding="{Binding Id}"/>
                                            <GridViewColumn Header="Version" Width="100" DisplayMemberBinding="{Binding Version}"/>
                                            <GridViewColumn Header="Match"   Width="100" DisplayMemberBinding="{Binding Tag}"/>
                                            <GridViewColumn Header="Source"  Width="80"  DisplayMemberBinding="{Binding Source}"/>
                                        </GridView>
                                    </ListView.View>
                                </ListView>
                            </Border>

                            <!-- Queue Section -->
                            <DockPanel Grid.Row="3" Margin="0,0,0,6">
                                <TextBlock DockPanel.Dock="Left"
                                           Text="&#x1F4CB; Install Queue:"
                                           FontWeight="SemiBold" VerticalAlignment="Center"/>
                                <TextBlock x:Name="QueueCount" DockPanel.Dock="Left"
                                           Foreground="{StaticResource WarningBrush}" Margin="8,0,0,0"
                                           VerticalAlignment="Center" Text="0 packages"/>
                                <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" HorizontalAlignment="Right">
                                    <Button x:Name="AddSelectedBtn" Content="+ Add Selected"
                                            Style="{StaticResource PrimaryBtn}" Margin="0,0,8,0"/>
                                    <Button x:Name="RemoveQueueBtn" Content="&#x2212; Remove"
                                            Style="{StaticResource SecondaryBtn}" Margin="0,0,8,0" IsEnabled="False"/>
                                    <Button x:Name="ClearQueueBtn" Content="Clear Queue"
                                            Style="{StaticResource DangerBtn}"/>
                                </StackPanel>
                            </DockPanel>

                            <Border Grid.Row="4" Background="{StaticResource SurfaceBrush}"
                                    BorderBrush="{StaticResource BorderBrush}" BorderThickness="1"
                                    CornerRadius="8" Padding="4" Margin="0,0,0,10"
                                    MaxHeight="140">
                                <ListBox x:Name="QueueList"
                                         Background="Transparent" BorderThickness="0"
                                         Foreground="#c9d1d9" FontSize="12"
                                         SelectionMode="Extended"
                                         ScrollViewer.VerticalScrollBarVisibility="Auto"/>
                            </Border>

                            <!-- Bottom Actions -->
                            <DockPanel Grid.Row="5" Margin="0,0,0,6">
                                <Button x:Name="InstallBtn" DockPanel.Dock="Right"
                                        Content="&#x1F680; Install All" FontSize="14"
                                        Style="{StaticResource PrimaryBtn}" Padding="28,10"
                                        IsEnabled="False"/>
                                <Button x:Name="ExportBtn" DockPanel.Dock="Right"
                                        Content="Export List" Margin="0,0,10,0"
                                        Style="{StaticResource SecondaryBtn}"/>
                                <Button x:Name="ImportBtn" DockPanel.Dock="Right"
                                        Content="Import List" Margin="0,0,8,0"
                                        Style="{StaticResource SecondaryBtn}"/>
                                <Button x:Name="InstallToggleLogBtn" DockPanel.Dock="Left"
                                        Content="Show Log"
                                        Style="{StaticResource SecondaryBtn}"/>
                                <TextBlock x:Name="ProgressText"
                                           VerticalAlignment="Center" Margin="12,0,0,0"
                                           Foreground="{StaticResource MutedText}"
                                           Text=""/>
                            </DockPanel>

                            <!-- Install Progress Bar -->
                            <Border x:Name="InstallProgressBarBorder" Grid.Row="6"
                                    Visibility="Collapsed" Margin="0,0,0,6"
                                    Background="#0d1117" CornerRadius="4" Height="6">
                                <Border x:Name="InstallProgressBarFill"
                                        Background="#58a6ff" CornerRadius="4"
                                        HorizontalAlignment="Left" Width="0"/>
                            </Border>

                            <!-- Install Log Panel -->
                            <Border x:Name="InstallLogPanel" Grid.Row="7"
                                    Visibility="Collapsed"
                                    Background="#0d1117"
                                    BorderBrush="#21262d" BorderThickness="1"
                                    CornerRadius="8" Padding="0"
                                    Height="180">
                                <TextBox x:Name="InstallLogBox"
                                         Background="Transparent"
                                         Foreground="#7ee787"
                                         FontFamily="Cascadia Mono,Consolas,Courier New"
                                         FontSize="11.5"
                                         BorderThickness="0"
                                         IsReadOnly="True"
                                         TextWrapping="Wrap"
                                         VerticalScrollBarVisibility="Auto"
                                         HorizontalScrollBarVisibility="Disabled"
                                         Padding="12,10"
                                         VerticalContentAlignment="Top"/>
                            </Border>
                        </Grid>
                    </TabItem>

                    <!-- ═══ UPDATES TAB ═══ -->
                    <TabItem Header="&#x1F504; Updates">
                        <Grid Margin="0,4,0,0">
                            <Grid.RowDefinitions>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="*"/>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="Auto"/>
                            </Grid.RowDefinitions>

                            <!-- Scan Bar -->
                            <DockPanel Grid.Row="0" Margin="0,0,0,10">
                                <Button x:Name="ScanUpdatesBtn" DockPanel.Dock="Left"
                                        Content="&#x1F50D; Scan for Updates"
                                        Style="{StaticResource PrimaryBtn}"/>
                                <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" HorizontalAlignment="Right">
                                    <Button x:Name="SelectAllUpdatesBtn" Content="Select All"
                                            Style="{StaticResource SecondaryBtn}" Margin="0,0,8,0"/>
                                    <Button x:Name="DeselectAllUpdatesBtn" Content="Deselect All"
                                            Style="{StaticResource SecondaryBtn}"/>
                                </StackPanel>
                            </DockPanel>

                            <!-- Update Status -->
                            <StackPanel Grid.Row="1" Margin="0,0,0,6">
                                <TextBlock x:Name="UpdateStatusText"
                                           Foreground="{StaticResource MutedText}"
                                           Text="Click 'Scan for Updates' to check for available upgrades."/>
                                <Border x:Name="ScanLoadingBorder" Height="4" Margin="0,4,0,0"
                                        Background="#21262d" CornerRadius="2"
                                        Visibility="Collapsed" ClipToBounds="True">
                                    <Border x:Name="ScanLoadingFill" Background="#58a6ff" CornerRadius="2"
                                            Width="120" HorizontalAlignment="Left">
                                        <Border.RenderTransform>
                                            <TranslateTransform x:Name="ScanLoadingTransform" X="-120"/>
                                        </Border.RenderTransform>
                                    </Border>
                                </Border>
                            </StackPanel>

                            <!-- Updates List -->
                            <Border Grid.Row="2" Background="{StaticResource SurfaceBrush}"
                                    BorderBrush="{StaticResource BorderBrush}" BorderThickness="1"
                                    CornerRadius="8" Padding="2" Margin="0,0,0,10">
                                <ListView x:Name="UpdatesList"
                                          Background="Transparent" BorderThickness="0"
                                          Foreground="#c9d1d9" FontSize="12.5"
                                          ScrollViewer.HorizontalScrollBarVisibility="Auto">
                                    <ListView.View>
                                        <GridView>
                                            <GridViewColumn Width="36">
                                                <GridViewColumn.CellTemplate>
                                                    <DataTemplate>
                                                        <CheckBox IsChecked="{Binding Selected}" Margin="4,0,0,0"/>
                                                    </DataTemplate>
                                                </GridViewColumn.CellTemplate>
                                            </GridViewColumn>
                                            <GridViewColumn Header="Name"        Width="220" DisplayMemberBinding="{Binding Name}"/>
                                            <GridViewColumn Header="ID"          Width="240" DisplayMemberBinding="{Binding Id}"/>
                                            <GridViewColumn Header="Installed"   Width="120" DisplayMemberBinding="{Binding CurrentVersion}"/>
                                            <GridViewColumn Header="Available"   Width="120" DisplayMemberBinding="{Binding NewVersion}"/>
                                            <GridViewColumn Header="Source"      Width="80"  DisplayMemberBinding="{Binding Source}"/>
                                        </GridView>
                                    </ListView.View>
                                </ListView>
                            </Border>

                            <!-- Update Actions -->
                            <DockPanel Grid.Row="3" Margin="0,0,0,6">
                                <Button x:Name="UpdateSelectedBtn" DockPanel.Dock="Right"
                                        Content="&#x2B06; Update Selected" FontSize="14"
                                        Style="{StaticResource PrimaryBtn}" Padding="28,10"
                                        IsEnabled="False"/>
                                <Button x:Name="ToggleLogBtn" DockPanel.Dock="Left"
                                        Content="Show Log"
                                        Style="{StaticResource SecondaryBtn}"/>
                                <TextBlock x:Name="UpdateProgressText"
                                           VerticalAlignment="Center" Margin="12,0,0,0"
                                           Foreground="{StaticResource MutedText}"
                                           Text=""/>
                            </DockPanel>

                            <!-- Progress Bar -->
                            <Border x:Name="ProgressBarBorder" Grid.Row="4"
                                    Visibility="Collapsed" Margin="0,0,0,6"
                                    Background="#0d1117" CornerRadius="4" Height="6">
                                <Border x:Name="ProgressBarFill"
                                        Background="#58a6ff" CornerRadius="4"
                                        HorizontalAlignment="Left" Width="0"/>
                            </Border>

                            <!-- Log Panel -->
                            <Border x:Name="LogPanel" Grid.Row="5"
                                    Visibility="Collapsed"
                                    Background="#0d1117"
                                    BorderBrush="#21262d" BorderThickness="1"
                                    CornerRadius="8" Padding="0"
                                    Height="180">
                                <TextBox x:Name="LogBox"
                                         Background="Transparent"
                                         Foreground="#7ee787"
                                         FontFamily="Cascadia Mono,Consolas,Courier New"
                                         FontSize="11.5"
                                         BorderThickness="0"
                                         IsReadOnly="True"
                                         TextWrapping="Wrap"
                                         VerticalScrollBarVisibility="Auto"
                                         HorizontalScrollBarVisibility="Disabled"
                                         Padding="12,10"
                                         VerticalContentAlignment="Top"/>
                            </Border>
                        </Grid>
                    </TabItem>

                    <!-- ═══ CUSTOM TAB ═══ -->
                    <TabItem Header="&#x2B07; Custom">
                        <Grid Margin="0,4,0,0">
                            <Grid.RowDefinitions>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="*"/>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="Auto"/>
                                <RowDefinition Height="Auto"/>
                            </Grid.RowDefinitions>

                            <!-- Add Package Row -->
                            <Grid Grid.Row="0" Margin="0,0,0,10">
                                <Grid.ColumnDefinitions>
                                    <ColumnDefinition Width="Auto"/>
                                    <ColumnDefinition Width="145"/>
                                    <ColumnDefinition Width="Auto"/>
                                    <ColumnDefinition Width="*"/>
                                    <ColumnDefinition Width="Auto"/>
                                    <ColumnDefinition Width="115"/>
                                    <ColumnDefinition Width="Auto"/>
                                </Grid.ColumnDefinitions>
                                <TextBlock Grid.Column="0" Text="Name" VerticalAlignment="Center"
                                           Foreground="{StaticResource MutedText}" Margin="0,0,8,0"/>
                                <TextBox x:Name="CustomNameBox" Grid.Column="1" Margin="0,0,12,0"/>
                                <TextBlock Grid.Column="2" Text="URL  (.msi / .exe)" VerticalAlignment="Center"
                                           Foreground="{StaticResource MutedText}" Margin="0,0,8,0"/>
                                <TextBox x:Name="CustomUrlBox" Grid.Column="3" Margin="0,0,12,0"/>
                                <TextBlock Grid.Column="4" Text="Silent Args" VerticalAlignment="Center"
                                           Foreground="{StaticResource MutedText}" Margin="0,0,8,0"/>
                                <TextBox x:Name="CustomArgsBox" Grid.Column="5" Margin="0,0,8,0"
                                         ToolTip="Optional. Leave blank to auto-detect (Inno Setup / NSIS). Override example: /S  or  /VERYSILENT /NORESTART"/>
                                <Button x:Name="CustomAddBtn" Grid.Column="6" Content="+ Add"
                                        Style="{StaticResource PrimaryBtn}"/>
                            </Grid>

                            <!-- Status -->
                            <StackPanel Grid.Row="1" Margin="0,0,0,6">
                                <TextBlock x:Name="CustomStatusText" Foreground="{StaticResource MutedText}"
                                           Text="Add packages with direct download URLs (.msi or .exe)."/>
                                <Border x:Name="CustomLoadingBorder" Height="4" Margin="0,4,0,0"
                                        Background="#21262d" CornerRadius="2"
                                        Visibility="Collapsed" ClipToBounds="True">
                                    <Border x:Name="CustomLoadingFill" Background="#58a6ff" CornerRadius="2"
                                            Width="120" HorizontalAlignment="Left">
                                        <Border.RenderTransform>
                                            <TranslateTransform x:Name="CustomLoadingTransform" X="-120"/>
                                        </Border.RenderTransform>
                                    </Border>
                                </Border>
                            </StackPanel>

                            <!-- Package List -->
                            <Border Grid.Row="2" Background="{StaticResource SurfaceBrush}"
                                    BorderBrush="{StaticResource BorderBrush}" BorderThickness="1"
                                    CornerRadius="8" Padding="2" Margin="0,0,0,10">
                                <ListView x:Name="CustomList"
                                          Background="Transparent" BorderThickness="0"
                                          Foreground="#c9d1d9" FontSize="12.5"
                                          ScrollViewer.HorizontalScrollBarVisibility="Auto">
                                    <ListView.View>
                                        <GridView>
                                            <GridViewColumn Width="36">
                                                <GridViewColumn.CellTemplate>
                                                    <DataTemplate>
                                                        <CheckBox IsChecked="{Binding Selected}" Margin="4,0,0,0"/>
                                                    </DataTemplate>
                                                </GridViewColumn.CellTemplate>
                                            </GridViewColumn>
                                            <GridViewColumn Header="Name"        Width="185" DisplayMemberBinding="{Binding Name}"/>
                                            <GridViewColumn Header="URL"         Width="340" DisplayMemberBinding="{Binding Url}"/>
                                            <GridViewColumn Header="Type"        Width="50"  DisplayMemberBinding="{Binding Type}"/>
                                            <GridViewColumn Header="Silent Args" Width="130" DisplayMemberBinding="{Binding Args}"/>
                                        </GridView>
                                    </ListView.View>
                                </ListView>
                            </Border>

                            <!-- Actions -->
                            <DockPanel Grid.Row="3" Margin="0,0,0,6">
                                <Button x:Name="CustomInstallBtn" DockPanel.Dock="Right"
                                        Content="&#x2B07; Install Selected" FontSize="14"
                                        Style="{StaticResource PrimaryBtn}" Padding="28,10"
                                        IsEnabled="False"/>
                                <Button x:Name="CustomExportBtn" DockPanel.Dock="Right"
                                        Content="Export List" Margin="0,0,10,0"
                                        Style="{StaticResource SecondaryBtn}"/>
                                <Button x:Name="CustomImportBtn" DockPanel.Dock="Right"
                                        Content="Import List" Margin="0,0,8,0"
                                        Style="{StaticResource SecondaryBtn}"/>
                                <Button x:Name="CustomToggleLogBtn" DockPanel.Dock="Left"
                                        Content="Show Log" Style="{StaticResource SecondaryBtn}"/>
                                <Button x:Name="CustomRemoveBtn" DockPanel.Dock="Left"
                                        Content="&#x2212; Remove Selected"
                                        Style="{StaticResource SecondaryBtn}"
                                        Margin="8,0,0,0" IsEnabled="False"/>
                                <TextBlock x:Name="CustomProgressText"
                                           VerticalAlignment="Center" Margin="12,0,0,0"
                                           Foreground="{StaticResource MutedText}" Text=""/>
                            </DockPanel>

                            <!-- Progress Bar -->
                            <Border x:Name="CustomProgressBarBorder" Grid.Row="4"
                                    Visibility="Collapsed" Margin="0,0,0,6"
                                    Background="#0d1117" CornerRadius="4" Height="6">
                                <Border x:Name="CustomProgressBarFill"
                                        Background="#58a6ff" CornerRadius="4"
                                        HorizontalAlignment="Left" Width="0"/>
                            </Border>

                            <!-- Log Panel -->
                            <Border x:Name="CustomLogPanel" Grid.Row="5"
                                    Visibility="Collapsed" Background="#0d1117"
                                    BorderBrush="#21262d" BorderThickness="1"
                                    CornerRadius="8" Padding="0" Height="180">
                                <TextBox x:Name="CustomLogBox"
                                         Background="Transparent" Foreground="#7ee787"
                                         FontFamily="Cascadia Mono,Consolas,Courier New"
                                         FontSize="11.5" BorderThickness="0"
                                         IsReadOnly="True" TextWrapping="Wrap"
                                         VerticalScrollBarVisibility="Auto"
                                         HorizontalScrollBarVisibility="Disabled"
                                         Padding="12,10" VerticalContentAlignment="Top"/>
                            </Border>
                        </Grid>
                    </TabItem>

                </TabControl>
            </Grid>
        </Grid>
    </Border>
</Window>
"@

# ── Build the Window ─────────────────────────────────────────
$reader = (New-Object System.Xml.XmlNodeReader $xaml)
$window = [Windows.Markup.XamlReader]::Load($reader)

# Grab named controls
$searchBox      = $window.FindName("SearchBox")
$sourceCombo    = $window.FindName("SourceCombo")
$searchBtn      = $window.FindName("SearchBtn")
$clearBtn       = $window.FindName("ClearBtn")
$statusText     = $window.FindName("StatusText")
$resultsList    = $window.FindName("ResultsList")
$addSelectedBtn = $window.FindName("AddSelectedBtn")
$clearQueueBtn  = $window.FindName("ClearQueueBtn")
$removeQueueBtn = $window.FindName("RemoveQueueBtn")
$queueList      = $window.FindName("QueueList")
$queueCount     = $window.FindName("QueueCount")
$installBtn     = $window.FindName("InstallBtn")
$exportBtn      = $window.FindName("ExportBtn")
$importBtn      = $window.FindName("ImportBtn")
$progressText           = $window.FindName("ProgressText")
$searchLoadingBorder    = $window.FindName("SearchLoadingBorder")
$searchLoadingTransform = $window.FindName("SearchLoadingTransform")
$scanLoadingBorder      = $window.FindName("ScanLoadingBorder")
$scanLoadingTransform   = $window.FindName("ScanLoadingTransform")

# Custom tab controls
$customNameBox          = $window.FindName("CustomNameBox")
$customUrlBox           = $window.FindName("CustomUrlBox")
$customAddBtn           = $window.FindName("CustomAddBtn")
$customStatusText       = $window.FindName("CustomStatusText")
# $customLoadingBorder    = $window.FindName("CustomLoadingBorder")
# $customLoadingTransform = $window.FindName("CustomLoadingTransform")
$customList             = $window.FindName("CustomList")
$customInstallBtn       = $window.FindName("CustomInstallBtn")
$customExportBtn        = $window.FindName("CustomExportBtn")
$customImportBtn        = $window.FindName("CustomImportBtn")
$customToggleLogBtn     = $window.FindName("CustomToggleLogBtn")
$customRemoveBtn        = $window.FindName("CustomRemoveBtn")
$customProgressText     = $window.FindName("CustomProgressText")
$customProgressBarBorder = $window.FindName("CustomProgressBarBorder")
$customProgressBarFill   = $window.FindName("CustomProgressBarFill")
$customLogPanel         = $window.FindName("CustomLogPanel")
$customLogBox           = $window.FindName("CustomLogBox")
$customArgsBox          = $window.FindName("CustomArgsBox")
$installToggleLogBtn   = $window.FindName("InstallToggleLogBtn")
$installLogPanel       = $window.FindName("InstallLogPanel")
$installLogBox         = $window.FindName("InstallLogBox")
$installProgressBarBorder = $window.FindName("InstallProgressBarBorder")
$installProgressBarFill   = $window.FindName("InstallProgressBarFill")

# Updates tab controls
$scanUpdatesBtn      = $window.FindName("ScanUpdatesBtn")
$selectAllUpdatesBtn = $window.FindName("SelectAllUpdatesBtn")
$deselectAllUpdatesBtn = $window.FindName("DeselectAllUpdatesBtn")
$updateStatusText    = $window.FindName("UpdateStatusText")
$updatesList         = $window.FindName("UpdatesList")
$updateSelectedBtn   = $window.FindName("UpdateSelectedBtn")
$updateProgressText  = $window.FindName("UpdateProgressText")
$toggleLogBtn        = $window.FindName("ToggleLogBtn")
$logPanel            = $window.FindName("LogPanel")
$logBox              = $window.FindName("LogBox")
$progressBarBorder   = $window.FindName("ProgressBarBorder")
$progressBarFill     = $window.FindName("ProgressBarFill")

# Window chrome controls
$titleBar = $window.FindName("TitleBar")
$minBtn   = $window.FindName("MinBtn")
$maxBtn   = $window.FindName("MaxBtn")
$closeBtn = $window.FindName("CloseWindowBtn")

# Populate search results list with default apps on startup
$defaultApps = @'
[
    { "Name": "1Password",                                      "Id": "AgileBits.1Password",                 "Source": "winget"  },
    { "Name": "Adobe Acrobat Pro",                              "Id": "Adobe.Acrobat.Pro",                   "Source": "winget"  },
    { "Name": "Adobe Acrobat Reader (32-bit)",                  "Id": "Adobe.Acrobat.Reader.32-bit",         "Source": "winget"  },
    { "Name": "Adobe Acrobat Reader (64-bit)",                  "Id": "Adobe.Acrobat.Reader.64-bit",         "Source": "winget"  },
    { "Name": "Battle.net Setup",                               "Id": "Blizzard.BattleNet",                  "Source": "winget"  },
    { "Name": "Bitwarden",                                      "Id": "Bitwarden.Bitwarden",                 "Source": "winget"  },
    { "Name": "Brave",                                          "Id": "Brave.Brave",                         "Source": "winget"  },
    { "Name": "Claude",                                         "Id": "Anthropic.Claude",                    "Source": "winget"  },
    { "Name": "CurseForge",                                     "Id": "Overwolf.CurseForge",                 "Source": "winget"  },
    { "Name": "Discord",                                        "Id": "Discord.Discord",                     "Source": "winget"  },
    { "Name": "DisplayLink Graphics",                           "Id": "DisplayLink.GraphicsDriver",          "Source": "winget"  },
    { "Name": "EA app",                                         "Id": "ElectronicArts.EADesktop",            "Source": "winget"  },
    { "Name": "Epic Games Launcher",                            "Id": "EpicGames.EpicGamesLauncher",         "Source": "winget"  },
    { "Name": "Foxit PDF Editor",                               "Id": "Foxit.PhantomPDF",                    "Source": "winget"  },
    { "Name": "Foxit PDF Reader",                               "Id": "Foxit.FoxitReader",                   "Source": "winget"  },
    { "Name": "GOG GALAXY",                                     "Id": "GOG.Galaxy",                          "Source": "winget"  },
    { "Name": "Google Chrome",                                  "Id": "Google.Chrome",                       "Source": "winget"  },
    { "Name": "HP Image Assistant",                             "Id": "HP.ImageAssistant",                   "Source": "winget"  },
    { "Name": "LastPass",                                       "Id": "LastPass.LastPass",                   "Source": "winget"  },
    { "Name": "Lenovo Commercial Vantage",                      "Id": "9NR5B8GVVM13",                        "Source": "msstore" },
    { "Name": "Lenovo Vantage",                                 "Id": "9WZDNCRFJ4MV",                        "Source": "msstore" },
    { "Name": "Microsoft .NET Runtime 11.0 Preview",            "Id": "Microsoft.DotNet.Runtime.Preview",    "Source": "winget"  },
    { "Name": "Microsoft .NET Runtime 10.0",                    "Id": "Microsoft.DotNet.Runtime.10",         "Source": "winget"  },
    { "Name": "Microsoft .NET Runtime 8.0",                     "Id": "Microsoft.DotNet.Runtime.8",          "Source": "winget"  },
    { "Name": "Microsoft .NET Runtime 9.0",                     "Id": "Microsoft.DotNet.Runtime.9",          "Source": "winget"  },
    { "Name": "Microsoft 365 Apps for enterprise",              "Id": "Microsoft.Office",                    "Source": "winget"  },
    { "Name": "Microsoft Edge",                                 "Id": "Microsoft.Edge",                      "Source": "winget"  },
    { "Name": "Microsoft Visual C++ v14 Redistributable (x64)", "Id": "Microsoft.VCRedist.2015+.x64",        "Source": "winget"  },
    { "Name": "Microsoft Visual C++ v14 Redistributable (x86)", "Id": "Microsoft.VCRedist.2015+.x86",        "Source": "winget"  },
    { "Name": "Microsoft Visual Studio Code",                   "Id": "Microsoft.VisualStudioCode",          "Source": "winget"  },
    { "Name": "Modrinth App",                                   "Id": "Modrinth.ModrinthApp",                "Source": "winget"  },
    { "Name": "Mozilla Firefox (en-US)",                        "Id": "Mozilla.Firefox",                     "Source": "winget"  },
    { "Name": "Notepad++",                                      "Id": "Notepad++.Notepad++",                 "Source": "winget"  },
    { "Name": "NVIDIA Control Panel",                           "Id": "9NF8H0H7WMLT",                        "Source": "msstore" },
    { "Name": "NVIDIA Profile Inspector",                       "Id": "Orbmu2k.nvidiaProfileInspector",      "Source": "winget"  },
    { "Name": "OBS Studio",                                     "Id": "OBSProject.OBSStudio",                "Source": "winget"  },
    { "Name": "Opera GX Stable",                                "Id": "Opera.OperaGX",                       "Source": "winget"  },
    { "Name": "Opera Stable",                                   "Id": "Opera.Opera",                         "Source": "winget"  },
    { "Name": "paint.net",                                      "Id": "dotPDN.PaintDotNet",                  "Source": "winget"  },
    { "Name": "Plex",                                           "Id": "Plex.Plex",                           "Source": "winget"  },
    { "Name": "Plex Media Server",                              "Id": "Plex.PlexMediaServer",                "Source": "winget"  },
    { "Name": "Plexamp",                                        "Id": "Plex.Plexamp",                        "Source": "winget"  },
    { "Name": "PowerToys",                                      "Id": "Microsoft.PowerToys",                 "Source": "winget"  },
    { "Name": "PuTTY",                                          "Id": "PuTTY.PuTTY",                         "Source": "winget"  },
    { "Name": "Remote Desktop Manager",                         "Id": "Devolutions.RemoteDesktopManager",    "Source": "winget"  },
    { "Name": "RTX Voice",                                      "Id": "Nvidia.RTXVoice",                     "Source": "winget"  },
    { "Name": "Spotify",                                        "Id": "Spotify.Spotify",                     "Source": "winget"  },
    { "Name": "Steam",                                          "Id": "Valve.Steam",                         "Source": "winget"  },
    { "Name": "Ubisoft Connect",                                "Id": "Ubisoft.Connect",                     "Source": "winget"  },
    { "Name": "VLC media player",                               "Id": "VideoLAN.VLC",                        "Source": "winget"  },
    { "Name": "WinSCP",                                         "Id": "WinSCP.WinSCP",                       "Source": "winget"  }
]
'@ | ConvertFrom-Json
foreach ($app in $defaultApps) {
    $resultsList.Items.Add([PSCustomObject]@{
        Selected = $false
        Name     = $app.Name
        Id       = $app.Id
        Version  = ''
        Tag      = ''
        Source   = $app.Source
    }) | Out-Null
}
$statusText.Text = "Fetching versions for suggested apps..."

# Fetch versions for default apps in the background (batches of 10 parallel processes)
$rsV = [RunspaceFactory]::CreateRunspace()
$rsV.ApartmentState = "STA"
$rsV.ThreadOptions  = "ReuseThread"
$rsV.Open()

$psV = [PowerShell]::Create()
$psV.Runspace = $rsV
[void]$psV.AddScript({
    param($apps)
    $batchSize = 10
    $versions  = @{}

    for ($i = 0; $i -lt $apps.Count; $i += $batchSize) {
        $batch = $apps[$i..([Math]::Min($i + $batchSize - 1, $apps.Count - 1))]

        $procs = foreach ($app in $batch) {
            $psi = New-Object System.Diagnostics.ProcessStartInfo
            $psi.FileName   = "winget"
            $psi.Arguments  = "show --id `"$($app.Id)`" --exact --source $($app.Source) --accept-source-agreements"
            $psi.RedirectStandardOutput = $true
            $psi.RedirectStandardError  = $true
            $psi.UseShellExecute = $false
            $psi.CreateNoWindow  = $true
            $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
            $proc = [System.Diagnostics.Process]::Start($psi)
            $errTask = $proc.StandardError.ReadToEndAsync()
            [PSCustomObject]@{ Id = $app.Id; Proc = $proc; ErrTask = $errTask }
        }

        foreach ($entry in $procs) {
            $raw = $entry.Proc.StandardOutput.ReadToEnd()
            $entry.Proc.WaitForExit()
            if ($raw -match '(?m)^\s*Version:\s*(.+)$') {
                $versions[$entry.Id] = $Matches[1].Trim()
            }
        }
    }
    $versions
}).AddParameter("apps", ($defaultApps | ForEach-Object { [PSCustomObject]@{ Id = $_.Id; Source = $_.Source } }))

$handleV = $psV.BeginInvoke()
$vCtx = @{ Ps = $psV; Rs = $rsV; Handle = $handleV; List = $resultsList; Status = $statusText; Count = $defaultApps.Count }
$vTimer = New-Object System.Windows.Threading.DispatcherTimer
$vTimer.Interval = [TimeSpan]::FromMilliseconds(500)
$vCtx.Timer = $vTimer
$vTimer.Add_Tick({
    if ($vCtx.Handle.IsCompleted) {
        $vCtx.Timer.Stop()
        $versions = @{}
        try {
            $raw = $vCtx.Ps.EndInvoke($vCtx.Handle)
            if ($raw -and $raw.Count -gt 0 -and $raw[0] -is [hashtable]) { $versions = $raw[0] }
        } catch {}
        $vCtx.Ps.Dispose()
        $vCtx.Rs.Close()

        $items = @($vCtx.List.Items)
        $vCtx.List.Items.Clear()
        foreach ($item in $items) {
            $ver = $versions[$item.Id]
            if ($ver) { $item.Version = $ver }
            $vCtx.List.Items.Add($item) | Out-Null
        }
        $vCtx.Status.Text = "Showing $($vCtx.Count) suggested apps — search to find more."
    }
})
$vTimer.Start()

# Drag to move (with restore-on-drag from maximized)
$titleBar.Add_MouseLeftButtonDown({
    param($s, $e)
    if ($e.ClickCount -eq 2) {
        # Double-click toggles maximize
        if ($window.WindowState -eq 'Maximized') {
            $window.WindowState = 'Normal'
        } else {
            $window.WindowState = 'Maximized'
        }
    } else {
        if ($window.WindowState -eq 'Maximized') {
            # Get mouse position relative to screen before restoring
            $point = [System.Windows.Input.Mouse]::GetPosition($window)
            $screenPoint = $window.PointToScreen($point)

            # Calculate proportional position within the window
            $ratioX = $point.X / $window.ActualWidth

            # Restore to normal
            $window.WindowState = 'Normal'

            # Reposition so mouse is at same proportional X and near top
            $window.Left = $screenPoint.X - ($window.Width * $ratioX)
            $window.Top  = $screenPoint.Y - 15

            $window.DragMove()
        } else {
            $window.DragMove()
        }
    }
})

# Minimize
$minBtn.Add_Click({ $window.WindowState = 'Minimized' })

# Maximize / Restore
$maxBtn.Add_Click({
    if ($window.WindowState -eq 'Maximized') {
        $window.WindowState = 'Normal'
    } else {
        $window.WindowState = 'Maximized'
    }
})

# Update max icon on state change and fix taskbar overlap
$outerBorder = $window.FindName("OuterBorder")

# Hook into Windows messages to properly constrain maximize bounds
$window.Add_SourceInitialized({
    $handle = (New-Object System.Windows.Interop.WindowInteropHelper($window)).Handle
    $source = [System.Windows.Interop.HwndSource]::FromHwnd($handle)
    $source.AddHook({
        param($hwnd, $msg, $wParam, $lParam, [ref]$handled)
        # WM_GETMINMAXINFO = 0x0024
        if ($msg -eq 0x0024) {
            $screen = [System.Windows.Forms.Screen]::FromHandle($hwnd)
            $workArea = $screen.WorkingArea
            $monitorArea = $screen.Bounds

            $info = [System.Runtime.InteropServices.Marshal]::PtrToStructure($lParam, [type][MINMAXINFO])
            $info.ptMaxPosition_x = $workArea.Left - $monitorArea.Left
            $info.ptMaxPosition_y = $workArea.Top - $monitorArea.Top
            $info.ptMaxSize_x = $workArea.Width
            $info.ptMaxSize_y = $workArea.Height
            [System.Runtime.InteropServices.Marshal]::StructureToPtr($info, $lParam, $true)
        }
        return [IntPtr]::Zero
    })
})

$window.Add_StateChanged({
    if ($window.WindowState -eq 'Maximized') {
        $maxBtn.Content = [char]0xE923  # Restore icon
        $outerBorder.BorderThickness = New-Object System.Windows.Thickness(0)
    } else {
        $maxBtn.Content = [char]0xE739  # Maximize icon
        $outerBorder.Padding = New-Object System.Windows.Thickness(0)
        $outerBorder.BorderThickness = New-Object System.Windows.Thickness(1)
    }
})

# Close
$closeBtn.Add_Click({ $window.Close() })

# ── Data Structures ──────────────────────────────────────────
# We use a simple PSObject list for the results and a queue hashtable

$script:installQueue   = [System.Collections.Generic.List[PSCustomObject]]::new()
$script:customPackages = [System.Collections.Generic.List[PSCustomObject]]::new()

function Update-QueueUI {
    $queueList.Items.Clear()
    foreach ($pkg in $script:installQueue) {
        $queueList.Items.Add("$($pkg.Name)  —  $($pkg.Id)  [$($pkg.Source)]") | Out-Null
    }
    $count = $script:installQueue.Count
    $queueCount.Text = "$count package$(if($count -ne 1){'s'})"
    $installBtn.IsEnabled = ($count -gt 0)
}

# ── Search Helpers ───────────────────────────────────────────
function Start-BufferingAnimation {
    param($loadingBorder, $loadingTransform)
    $loadingBorder.Visibility = 'Visible'
    $anim = New-Object System.Windows.Media.Animation.DoubleAnimation
    $anim.From = -120
    $anim.To = 900
    $anim.Duration = [System.Windows.Duration]::new([TimeSpan]::FromSeconds(1.0))
    $anim.AutoReverse = $true
    $anim.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
    $loadingTransform.BeginAnimation(
        [System.Windows.Media.TranslateTransform]::XProperty, $anim)
}

function Stop-BufferingAnimation {
    param($loadingBorder, $loadingTransform)
    $loadingTransform.BeginAnimation(
        [System.Windows.Media.TranslateTransform]::XProperty, $null)
    $loadingBorder.Visibility = 'Collapsed'
}

# ── Search Function ──────────────────────────────────────────
function Join-WinGetArguments {
    param([string[]]$Values)
    $quoted = foreach ($value in $Values) {
        '"' + (($value -replace '(\\*)"', '$1$1\"') -replace '(\\+)$', '$1$1') + '"'
    }
    $quoted -join ' '
}

function ConvertTo-QueueEntry {
    param($Entry)
    if ($Entry.Name -isnot [string] -or [string]::IsNullOrWhiteSpace($Entry.Name) -or
        $Entry.Name -match '[\x00-\x1f\x7f]' -or $Entry.Id -isnot [string] -or
        $Entry.Id -cnotmatch '\A[A-Za-z0-9][A-Za-z0-9._+-]*\z' -or
        $Entry.Source -isnot [string] -or $Entry.Source -notin @('winget', 'msstore')) {
        throw 'Each entry needs a name, a valid package ID, and a winget or msstore source.'
    }
    $Entry
}

function Invoke-WingetSearch {
    param([string]$Query, [string]$Source)

    $resultsList.Items.Clear()
    $statusText.Text = "Searching for '$Query'..."
    Start-BufferingAnimation $searchLoadingBorder $searchLoadingTransform
    $searchBtn.IsEnabled = $false
    $clearBtn.IsEnabled  = $false

    $rs = [RunspaceFactory]::CreateRunspace()
    $rs.ApartmentState = "STA"
    $rs.ThreadOptions  = "ReuseThread"
    $rs.Open()

    $ps = [PowerShell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript({
        param([string]$Query, [string]$Source, [string]$joinDefinition)
        $joinArguments = [scriptblock]::Create($joinDefinition)
        [Console]::OutputEncoding = [System.Text.Encoding]::UTF8

        $sources = @()
        switch ($Source) {
            "winget"  { $sources = @("winget") }
            "msstore" { $sources = @("msstore") }
            "Both"    { $sources = @("winget","msstore") }
        }

        $allResults = [System.Collections.Generic.List[PSCustomObject]]::new()

        foreach ($src in $sources) {
            try {
                $psi = New-Object System.Diagnostics.ProcessStartInfo
                $psi.FileName = "winget"
                $psi.Arguments = & $joinArguments @("search", "--query", $Query, "--source", $src, "--accept-source-agreements", "--disable-interactivity")
                $psi.RedirectStandardOutput = $true
                $psi.RedirectStandardError  = $true
                $psi.UseShellExecute = $false
                $psi.CreateNoWindow  = $true
                $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
                $proc = [System.Diagnostics.Process]::Start($psi)
                $raw  = $proc.StandardOutput.ReadToEnd()
                $proc.WaitForExit()
                $raw   = $raw -replace '\x1b\[[0-9;]*[A-Za-z]', ''
                $raw   = $raw -replace "`r`n", "`n"
                $lines = ($raw -split "`n") | ForEach-Object {
                    $idx = $_.LastIndexOf("`r")
                    if ($idx -ge 0) { $_.Substring($idx + 1) } else { $_ }
                }

                $dashIdx = -1
                for ($i = 0; $i -lt $lines.Count; $i++) {
                    if ($lines[$i] -match '^-{3,}\s*-{3,}') { $dashIdx = $i; break }
                }
                if ($dashIdx -lt 1) { continue }

                $headerLine = $lines[$dashIdx - 1]
                $namePos    = 0
                $idPos      = $headerLine.IndexOf('Id')
                $verPos     = $headerLine.IndexOf('Version')
                $matchPos   = $headerLine.IndexOf('Match')
                $sourcePos  = $headerLine.IndexOf('Source')

                if ($idPos -lt 0 -or $verPos -lt 0) { continue }

                $columns = [System.Collections.Generic.List[PSCustomObject]]::new()
                $columns.Add([PSCustomObject]@{ Name = 'Name';    Pos = $namePos })
                $columns.Add([PSCustomObject]@{ Name = 'Id';      Pos = $idPos })
                $columns.Add([PSCustomObject]@{ Name = 'Version'; Pos = $verPos })
                if ($matchPos  -ge 0) { $columns.Add([PSCustomObject]@{ Name = 'Match';  Pos = $matchPos }) }
                if ($sourcePos -ge 0) { $columns.Add([PSCustomObject]@{ Name = 'Source'; Pos = $sourcePos }) }
                $columns = $columns | Sort-Object Pos

                for ($i = $dashIdx + 1; $i -lt $lines.Count; $i++) {
                    $line = $lines[$i]
                    if ($line.Trim().Length -lt 3) { continue }
                    if ($line -match '\d+\s+package[s]?\s+found' -or
                        $line -match 'No package found' -or
                        $line -match 'results match') { continue }

                    $parsed = @{}
                    for ($ci = 0; $ci -lt $columns.Count; $ci++) {
                        $start = $columns[$ci].Pos
                        $len   = if ($ci + 1 -lt $columns.Count) { $columns[$ci+1].Pos - $start } else { $line.Length - $start }
                        if ($start -ge $line.Length) { $parsed[$columns[$ci].Name] = ""; continue }
                        $end       = [Math]::Min($start + $len, $line.Length)
                        $actualLen = $end - $start
                        if ($actualLen -le 0) { $parsed[$columns[$ci].Name] = ""; continue }
                        $parsed[$columns[$ci].Name] = $line.Substring($start, $actualLen).Trim()
                    }

                    $pkgName = $parsed['Name']
                    $pkgId   = $parsed['Id']
                    $pkgVer  = if ($parsed.ContainsKey('Version')) { $parsed['Version'] } else { "" }
                    $pkgTag  = if ($parsed.ContainsKey('Match'))   { $parsed['Match'] }   else { "" }
                    $pkgTag  = $pkgTag -replace '^(?:Tag|ProductCode|Moniker|Command|Description):\s*', ''

                    if ($pkgName -ne "" -and $pkgId -ne "") {
                        $allResults.Add([PSCustomObject]@{
                            Selected = $false
                            Name     = $pkgName
                            Id       = $pkgId
                            Version  = $pkgVer
                            Tag      = $pkgTag
                            Source   = $src
                        })
                    }
                }
            } catch {}
        }

        $queryLower   = $Query.ToLower()
        $queryWords   = $queryLower -split '\s+' | Where-Object { $_ -ne '' }
        $totalResults = $allResults.Count

        $scored = for ($ri = 0; $ri -lt $allResults.Count; $ri++) {
            $r         = $allResults[$ri]
            $nameLower = $r.Name.ToLower()
            $idLower   = $r.Id.ToLower()
            $idParts   = $idLower -split '\.'
            $nameWords = $nameLower -split '[\s\-_()]+' | Where-Object { $_ -ne '' }

            $score = 0
            if ($nameLower -eq $queryLower)              { $score += 100 }
            elseif ($nameLower.StartsWith($queryLower))  { $score += 80 }

            foreach ($part in $idParts) {
                if ($part -eq $queryLower) { $score += 70; break }
            }

            $allWordsMatch = $true
            foreach ($qw in $queryWords) {
                $wordFound = $false
                foreach ($nw in $nameWords) {
                    if ($nw -eq $qw -or $nw.StartsWith($qw)) { $wordFound = $true; break }
                }
                if (-not $wordFound) { $allWordsMatch = $false; break }
            }
            if ($allWordsMatch -and $queryWords.Count -gt 0) { $score += 60 }

            if ($nameLower -match ('\b' + [regex]::Escape($queryLower) + '\b')) { $score += 50 }
            if ($idLower   -match ('\b' + [regex]::Escape($queryLower) + '\b')) { $score += 40 }
            if ($nameLower.Contains($queryLower)) { $score += 30 }

            $idSubstring = $false
            foreach ($part in $idParts) {
                if ($part.Contains($queryLower)) { $idSubstring = $true; break }
            }
            if ($idSubstring) { $score += 20 }
            if ($score -lt 20 -and $idLower.Contains($queryLower)) { $score += 15 }
            if ($score -eq 0) { $score = 5 }

            $positionBoost = if ($totalResults -gt 1) {
                [Math]::Round(25 * (1 - ($ri / ($totalResults - 1))), 2)
            } else { 25 }

            [PSCustomObject]@{ Item = $r; Score = $score + $positionBoost }
        }

        $scored | Sort-Object -Property Score -Descending
    }).AddParameter("Query", $Query).AddParameter("Source", $Source).AddParameter("joinDefinition", ${function:Join-WinGetArguments}.ToString())

    $handle = $ps.BeginInvoke()

    $ctx = @{
        Ps       = $ps
        Rs       = $rs
        Handle   = $handle
        Query    = $Query
        List     = $resultsList
        Status   = $statusText
        SrchBtn  = $searchBtn
        ClrBtn   = $clearBtn
        LdBorder = $searchLoadingBorder
        LdXform  = $searchLoadingTransform
    }
    $timer = New-Object System.Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(100)
    $ctx.Timer = $timer

    $timer.Add_Tick({
        if ($ctx.Handle.IsCompleted) {
            $ctx.Timer.Stop()
            $results = @()
            try { $results = $ctx.Ps.EndInvoke($ctx.Handle) } catch {}
            $ctx.Ps.Dispose()
            $ctx.Rs.Close()

            Stop-BufferingAnimation $ctx.LdBorder $ctx.LdXform
            $ctx.SrchBtn.IsEnabled = $true
            $ctx.ClrBtn.IsEnabled  = $true

            $ctx.List.Items.Clear()
            foreach ($r in $results) {
                if ($null -ne $r -and $null -ne $r.Item) {
                    $ctx.List.Items.Add($r.Item) | Out-Null
                }
            }

            $count = $ctx.List.Items.Count
            $ctx.Status.Text = if ($count -eq 0) {
                "No results found for '$($ctx.Query)'. Try a different term or source."
            } else {
                "Found $count result(s) for '$($ctx.Query)'."
            }
        }
    }.GetNewClosure())

    $timer.Start()
}

# ── Event Handlers ───────────────────────────────────────────

# Search
$searchBtn.Add_Click({
    $query = $searchBox.Text.Trim()
    if ($query -eq "") { return }
    $src = ($sourceCombo.SelectedItem).Content
    Invoke-WingetSearch -Query $query -Source $src
})

# Enter key triggers search
$searchBox.Add_KeyDown({
    param($s, $e)
    if ($e.Key -eq 'Return' -and $searchBtn.IsEnabled) {
        $searchBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent)))
    }
})

# Clear search results
$clearBtn.Add_Click({
    $resultsList.Items.Clear()
    $searchBox.Text = ""
    $statusText.Text = "Ready — enter a search term above."
})

# Add selected to queue
$addSelectedBtn.Add_Click({
    $added = 0
    foreach ($item in $resultsList.Items) {
        if ($item.Selected) {
            # Avoid duplicates
            $exists = $script:installQueue | Where-Object { $_.Id -eq $item.Id -and $_.Source -eq $item.Source }
            if (-not $exists) {
                $script:installQueue.Add([PSCustomObject]@{
                    Name    = $item.Name
                    Id      = $item.Id
                    Version = $item.Version
                    Source  = $item.Source
                })
                $added++
            }
            $item.Selected = $false
        }
    }
    $resultsList.Items.Refresh()
    Update-QueueUI
    if ($added -gt 0) { $statusText.Text = "Added $added package(s) to queue." }
})

# Clear queue
$clearQueueBtn.Add_Click({
    $script:installQueue.Clear()
    Update-QueueUI
    $statusText.Text = "Install queue cleared."
})

# Remove selected from queue
$queueList.Add_SelectionChanged({
    $removeQueueBtn.IsEnabled = ($queueList.SelectedItems.Count -gt 0)
})

$removeQueueBtn.Add_Click({
    $count = $queueList.SelectedItems.Count
    if ($count -eq 0) { return }
    for ($i = $queueList.Items.Count - 1; $i -ge 0; $i--) {
        if ($queueList.SelectedItems.Contains($queueList.Items[$i])) {
            $script:installQueue.RemoveAt($i)
        }
    }
    Update-QueueUI
    $statusText.Text = "Removed $count package$(if($count -ne 1){'s'}) from queue."
})

$queueList.Add_KeyDown({
    param($s, $e)
    if ($e.Key -eq 'Delete' -and $removeQueueBtn.IsEnabled) {
        $removeQueueBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs(
            [System.Windows.Controls.Primitives.ButtonBase]::ClickEvent)))
    }
})

# Export queue to JSON
$exportBtn.Add_Click({
    if ($script:installQueue.Count -eq 0) {
        $statusText.Text = "Nothing to export — queue is empty."
        return
    }
    $dlg = New-Object Microsoft.Win32.SaveFileDialog
    $dlg.Filter = "JSON files (*.json)|*.json|Text files (*.txt)|*.txt"
    $dlg.FileName = "winget-install-list"
    if ($dlg.ShowDialog()) {
        $export = $script:installQueue | Select-Object Name, Id, Source
        $export | ConvertTo-Json -Depth 3 | Set-Content -Path $dlg.FileName -Encoding UTF8
        $statusText.Text = "Exported $($script:installQueue.Count) package(s) to $($dlg.FileName)"
    }
})

# Import queue from JSON
$importBtn.Add_Click({
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Filter = "JSON files (*.json)|*.json|All files (*.*)|*.*"
    if ($dlg.ShowDialog()) {
        try {
            $imported = Get-Content -Path $dlg.FileName -Raw | ConvertFrom-Json
            $count = 0
            $validated = @(foreach ($entry in $imported) { ConvertTo-QueueEntry $entry })
            foreach ($pkg in $validated) {
                $exists = $script:installQueue | Where-Object { $_.Id -eq $pkg.Id -and $_.Source -eq $pkg.Source }
                if (-not $exists) {
                    $script:installQueue.Add([PSCustomObject]@{
                        Name    = $pkg.Name
                        Id      = $pkg.Id
                        Version = if ($pkg.Version) { $pkg.Version } else { "" }
                        Source  = $pkg.Source
                    })
                    $count++
                }
            }
            Update-QueueUI
            $statusText.Text = "Imported $count package(s) from file."
        } catch {
            $statusText.Text = "Import failed: $($_.Exception.Message)"
        }
    }
})

# Install toggle log
$installToggleLogBtn.Add_Click({
    if ($installLogPanel.Visibility -eq 'Collapsed') {
        $installLogPanel.Visibility = 'Visible'
        $installToggleLogBtn.Content = "Hide Log"
    } else {
        $installLogPanel.Visibility = 'Collapsed'
        $installToggleLogBtn.Content = "Show Log"
    }
})

# Install all
$installBtn.Add_Click({
    if ($script:installQueue.Count -eq 0) { return }

    $total   = $script:installQueue.Count
    $current = 0
    $failed  = [System.Collections.Generic.List[string]]::new()

    # Set log mode to install tab
    $script:logMode = 'install'
    $script:updateTotal   = $total
    $script:updateCurrent = 0

    # Disable buttons during install
    $installBtn.IsEnabled      = $false
    $searchBtn.IsEnabled       = $false
    $addSelectedBtn.IsEnabled  = $false
    $removeQueueBtn.IsEnabled  = $false
    $clearQueueBtn.IsEnabled   = $false
    $importBtn.IsEnabled       = $false
    $exportBtn.IsEnabled       = $false

    # Auto-show log panel
    $installLogPanel.Visibility = 'Visible'
    $installToggleLogBtn.Content = "Hide Log"
    Write-Log "" -Clear

    $installed = @()
    foreach ($pkg in $script:installQueue.ToArray()) {
        $current++
        $script:updateCurrent = $current
        $progressText.Text = "Installing $current / $total : $($pkg.Name)..."
        $statusText.Text   = "Installing $($pkg.Name)..."

        Write-Log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        Write-Log "[$current/$total] Installing: $($pkg.Name)  ($($pkg.Id))"
        Write-Log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

        $basePct = [Math]::Round(($current - 1) / $total * 100)
        Set-ProgressBar -Percent $basePct

        try {
            $installArgs = @("install", "--exact", "--id", $pkg.Id,
                      "--accept-package-agreements", "--accept-source-agreements",
                      "--silent")
            if ($pkg.Source -ne "") {
                $installArgs += @("--source", $pkg.Source)
            }

            $exitCode = Invoke-WingetWithLog -Arguments $installArgs

            if ($exitCode -ne 0) {
                Write-Log "  ✗ Failed (exit code: $exitCode)"
                $failed.Add("$($pkg.Name) ($($pkg.Id))")
            } else {
                $installed += $pkg
                Write-Log "  ✓ Installed successfully"
            }
        } catch {
            Write-Log "  ✗ Error: $($_.Exception.Message)"
            $failed.Add("$($pkg.Name) ($($pkg.Id))")
        }

        Write-Log ""
    }

    # Complete
    Set-ProgressBar -Percent 100
    Start-Sleep -Milliseconds 300
    Set-ProgressBar -Percent 0
    $script:updateTotal   = 0
    $script:updateCurrent = 0

    # Re-enable buttons
    $searchBtn.IsEnabled      = $true
    $addSelectedBtn.IsEnabled = $true
    $clearQueueBtn.IsEnabled  = $true
    $importBtn.IsEnabled      = $true
    $exportBtn.IsEnabled      = $true
    $removeQueueBtn.IsEnabled = ($queueList.SelectedItems.Count -gt 0)

    foreach ($pkg in $installed) { $null = $script:installQueue.Remove($pkg) }
    Update-QueueUI
    if ($failed.Count -eq 0) {
        $statusText.Text   = "All $total package(s) installed successfully!"
        $progressText.Text = "Done."
        Write-Log "═══════════════════════════════════════"
        Write-Log "  All $total package(s) installed successfully!"
        Write-Log "═══════════════════════════════════════"
    } else {
        $statusText.Text   = "Completed with $($failed.Count) failure(s): $($failed -join ', ')"
        $progressText.Text = "$($total - $failed.Count) succeeded, $($failed.Count) failed."
        Write-Log "═══════════════════════════════════════"
        Write-Log "  $($total - $failed.Count) succeeded, $($failed.Count) failed"
        Write-Log ""
        Write-Log "  Failed packages:"
        foreach ($f in $failed) {
            Write-Log "    ✗ $f"
        }
        Write-Log "═══════════════════════════════════════"
    }

    $installBtn.IsEnabled = ($script:installQueue.Count -gt 0)
})

# ── Launch ───────────────────────────────────────────────────

# Click row to toggle on Updates list too
$updatesList.Add_PreviewMouseLeftButtonUp({
    param($s, $e)
    $source = $e.OriginalSource
    while ($source -ne $null -and $source -isnot [System.Windows.Controls.CheckBox]) {
        $source = [System.Windows.Media.VisualTreeHelper]::GetParent($source)
    }
    if ($source -isnot [System.Windows.Controls.CheckBox]) {
        # Clicked on the row, not the checkbox — toggle manually
        $hit = $e.OriginalSource
        while ($hit -ne $null -and $hit -isnot [System.Windows.Controls.ListViewItem]) {
            $hit = [System.Windows.Media.VisualTreeHelper]::GetParent($hit)
        }
        if ($hit -ne $null -and $hit.Content -ne $null) {
            $hit.Content.Selected = -not $hit.Content.Selected
            $updatesList.Items.Refresh()
        }
    }
    # Always update button state after any click (checkbox or row)
    $window.Dispatcher.BeginInvoke([Action]{
        $anySelected = $false
        foreach ($item in $updatesList.Items) { if ($item.Selected) { $anySelected = $true; break } }
        $updateSelectedBtn.IsEnabled = $anySelected
    }, [Windows.Threading.DispatcherPriority]::Input)
})

# Also handle checkbox clicks on the Install tab for consistency
$resultsList.Add_PreviewMouseLeftButtonUp({
    param($s, $e)
    $source = $e.OriginalSource
    while ($source -ne $null -and $source -isnot [System.Windows.Controls.CheckBox]) {
        $source = [System.Windows.Media.VisualTreeHelper]::GetParent($source)
    }
    if ($source -isnot [System.Windows.Controls.CheckBox]) {
        $hit = $e.OriginalSource
        while ($hit -ne $null -and $hit -isnot [System.Windows.Controls.ListViewItem]) {
            $hit = [System.Windows.Media.VisualTreeHelper]::GetParent($hit)
        }
        if ($hit -ne $null -and $hit.Content -ne $null) {
            $hit.Content.Selected = -not $hit.Content.Selected
            $resultsList.Items.Refresh()
        }
    }
})

# ── Updates: Scan Function ───────────────────────────────────
function Invoke-WingetUpgradeCheck {
    $updatesList.Items.Clear()
    $updateStatusText.Text = "Scanning for available updates..."
    $updateSelectedBtn.IsEnabled = $false
    $scanUpdatesBtn.IsEnabled    = $false
    Start-BufferingAnimation $scanLoadingBorder $scanLoadingTransform

    $rs = [RunspaceFactory]::CreateRunspace()
    $rs.ApartmentState = "STA"
    $rs.ThreadOptions  = "ReuseThread"
    $rs.Open()

    $ps = [PowerShell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript({
        [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
        $allUpdates = [System.Collections.Generic.List[PSCustomObject]]::new()

        try {
            $psi = New-Object System.Diagnostics.ProcessStartInfo
            $psi.FileName = "winget"
            $psi.Arguments = "upgrade --include-unknown --accept-source-agreements"
            $psi.RedirectStandardOutput = $true
            $psi.RedirectStandardError  = $true
            $psi.UseShellExecute = $false
            $psi.CreateNoWindow  = $true
            $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
            $proc = [System.Diagnostics.Process]::Start($psi)
            $raw  = $proc.StandardOutput.ReadToEnd()
            $proc.WaitForExit()
            $lines = $raw -split "`r?`n"

            $dashIdx = -1
            for ($i = 0; $i -lt $lines.Count; $i++) {
                if ($lines[$i] -match '^-{3,}\s*-{3,}') { $dashIdx = $i; break }
            }
            if ($dashIdx -ge 1) {
                $headerLine = $lines[$dashIdx - 1]
                $namePos    = 0
                $idPos      = $headerLine.IndexOf('Id')
                $verPos     = $headerLine.IndexOf('Version')
                $availPos   = $headerLine.IndexOf('Available')
                $sourcePos  = $headerLine.IndexOf('Source')

                if ($idPos -ge 0 -and $verPos -ge 0) {
                    $columns = [System.Collections.Generic.List[PSCustomObject]]::new()
                    $columns.Add([PSCustomObject]@{ Name = 'Name';      Pos = $namePos })
                    $columns.Add([PSCustomObject]@{ Name = 'Id';        Pos = $idPos })
                    $columns.Add([PSCustomObject]@{ Name = 'Version';   Pos = $verPos })
                    if ($availPos  -ge 0) { $columns.Add([PSCustomObject]@{ Name = 'Available'; Pos = $availPos }) }
                    if ($sourcePos -ge 0) { $columns.Add([PSCustomObject]@{ Name = 'Source';    Pos = $sourcePos }) }
                    $columns = $columns | Sort-Object Pos

                    for ($i = $dashIdx + 1; $i -lt $lines.Count; $i++) {
                        $line = $lines[$i]
                        if ($line.Trim().Length -lt 3) { continue }
                        if ($line -match '\d+\s+upgrade[s]?\s+available' -or
                            $line -match 'No installed package' -or
                            $line -match 'winget upgrade' -or
                            $line -match 'The following packages') { continue }

                        $parsed = @{}
                        for ($ci = 0; $ci -lt $columns.Count; $ci++) {
                            $start = $columns[$ci].Pos
                            $len   = if ($ci + 1 -lt $columns.Count) { $columns[$ci+1].Pos - $start } else { $line.Length - $start }
                            if ($start -ge $line.Length) { $parsed[$columns[$ci].Name] = ""; continue }
                            $end       = [Math]::Min($start + $len, $line.Length)
                            $actualLen = $end - $start
                            if ($actualLen -le 0) { $parsed[$columns[$ci].Name] = ""; continue }
                            $parsed[$columns[$ci].Name] = $line.Substring($start, $actualLen).Trim()
                        }

                        $pkgName = $parsed['Name']
                        $pkgId   = $parsed['Id']
                        $curVer  = if ($parsed.ContainsKey('Version'))   { $parsed['Version'] }   else { "" }
                        $newVer  = if ($parsed.ContainsKey('Available')) { $parsed['Available'] } else { "" }
                        $pkgSrc  = if ($parsed.ContainsKey('Source'))    { $parsed['Source'] }    else { "" }

                        if ($pkgName -ne "" -and $pkgId -ne "" -and $newVer -ne "") {
                            $allUpdates.Add([PSCustomObject]@{
                                Selected       = $false
                                Name           = $pkgName
                                Id             = $pkgId
                                CurrentVersion = $curVer
                                NewVersion     = $newVer
                                Source         = $pkgSrc
                            })
                        }
                    }
                }
            }
        } catch {}

        foreach ($u in $allUpdates) { $u }
    })

    $handle = $ps.BeginInvoke()

    $ctx = @{
        Ps       = $ps
        Rs       = $rs
        Handle   = $handle
        List     = $updatesList
        Status   = $updateStatusText
        ScanBtn  = $scanUpdatesBtn
        SelBtn   = $updateSelectedBtn
        LdBorder = $scanLoadingBorder
        LdXform  = $scanLoadingTransform
    }
    $timer = New-Object System.Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(100)
    $ctx.Timer = $timer

    $timer.Add_Tick({
        if ($ctx.Handle.IsCompleted) {
            $ctx.Timer.Stop()
            $updates = @()
            try { $updates = $ctx.Ps.EndInvoke($ctx.Handle) } catch {}
            $ctx.Ps.Dispose()
            $ctx.Rs.Close()

            Stop-BufferingAnimation $ctx.LdBorder $ctx.LdXform
            $ctx.ScanBtn.IsEnabled = $true

            $ctx.List.Items.Clear()
            foreach ($r in $updates) {
                if ($null -ne $r) { $ctx.List.Items.Add($r) | Out-Null }
            }

            $ctx.Status.Text = if ($ctx.List.Items.Count -eq 0) {
                "Everything is up to date!"
            } else {
                "Found $($ctx.List.Items.Count) package(s) with available updates."
            }
        }
    }.GetNewClosure())

    $timer.Start()
}

# Scan button
$scanUpdatesBtn.Add_Click({ Invoke-WingetUpgradeCheck })

# Select All
$selectAllUpdatesBtn.Add_Click({
    foreach ($item in $updatesList.Items) { $item.Selected = $true }
    $updatesList.Items.Refresh()
    $updateSelectedBtn.IsEnabled = ($updatesList.Items.Count -gt 0)
})

# Deselect All
$deselectAllUpdatesBtn.Add_Click({
    foreach ($item in $updatesList.Items) { $item.Selected = $false }
    $updatesList.Items.Refresh()
    $updateSelectedBtn.IsEnabled = $false
})

# Toggle log panel
$toggleLogBtn.Add_Click({
    if ($logPanel.Visibility -eq 'Collapsed') {
        $logPanel.Visibility = 'Visible'
        $toggleLogBtn.Content = "Hide Log"
    } else {
        $logPanel.Visibility = 'Collapsed'
        $toggleLogBtn.Content = "Show Log"
    }
})

# Current log mode: 'install' or 'update'
$script:logMode = 'update'

# Helper: append to log box
function Write-Log {
    param([string]$Text, [switch]$Clear, [switch]$ReplaceLast)
    $box = if ($script:logMode -eq 'install') { $installLogBox } elseif ($script:logMode -eq 'custom') { $customLogBox } else { $logBox }
    if ($Clear) { $box.Text = "" }
    if ($ReplaceLast -and $box.Text.Length -gt 0) {
        $lastNL = $box.Text.LastIndexOf("`n")
        if ($lastNL -ge 0) {
            $box.Text = $box.Text.Substring(0, $lastNL + 1) + $Text
        } else {
            $box.Text = $Text
        }
    } else {
        if ($box.Text.Length -gt 0 -and -not $box.Text.EndsWith("`n")) {
            $box.AppendText("`r`n")
        }
        $box.AppendText($Text)
    }
    $box.ScrollToEnd()
    $window.Dispatcher.Invoke([Action]{}, [Windows.Threading.DispatcherPriority]::Background)
}

# Helper: update progress bar
function Set-ProgressBar {
    param([int]$Percent)
    $border = if ($script:logMode -eq 'install') { $installProgressBarBorder } elseif ($script:logMode -eq 'custom') { $customProgressBarBorder } else { $progressBarBorder }
    $fill   = if ($script:logMode -eq 'install') { $installProgressBarFill }   elseif ($script:logMode -eq 'custom') { $customProgressBarFill }   else { $progressBarFill }
    if ($Percent -le 0) {
        $border.Visibility = 'Collapsed'
        return
    }
    $border.Visibility = 'Visible'
    $totalWidth = $border.ActualWidth
    if ($totalWidth -le 0) { $totalWidth = 400 }
    $fill.Width = [Math]::Max(4, ($totalWidth * $Percent / 100))
    $window.Dispatcher.Invoke([Action]{}, [Windows.Threading.DispatcherPriority]::Background)
}

# Helper: run winget with real-time output capture (non-blocking)
$script:wingetInvokeCount = 0
function Invoke-WingetWithLog {
    param([string[]]$Arguments)

    $script:wingetInvokeCount++
    $outId = "WingetOut_$($script:wingetInvokeCount)"
    $errId = "WingetErr_$($script:wingetInvokeCount)"

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "winget"
    $psi.Arguments = Join-WinGetArguments $Arguments
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError  = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding  = [System.Text.Encoding]::UTF8

    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi

    $script:lastWasProgress = $false
    $script:downloadUrl = ""

    $outBuffer = [System.Collections.Concurrent.ConcurrentQueue[string]]::new()
    $errBuffer = [System.Collections.Concurrent.ConcurrentQueue[string]]::new()

    $proc.EnableRaisingEvents = $true

    $proc.Start() | Out-Null
    $proc.BeginOutputReadLine()
    $proc.BeginErrorReadLine()

    Register-ObjectEvent -InputObject $proc -EventName OutputDataReceived -SourceIdentifier $outId -Action {
        $line = $Event.SourceEventArgs.Data
        if ($null -ne $line) {
            [void]$Event.MessageData.Enqueue($line)
        }
    } -MessageData $outBuffer | Out-Null

    Register-ObjectEvent -InputObject $proc -EventName ErrorDataReceived -SourceIdentifier $errId -Action {
        $line = $Event.SourceEventArgs.Data
        if ($null -ne $line) {
            [void]$Event.MessageData.Enqueue($line)
        }
    } -MessageData $errBuffer | Out-Null

    # Poll for output while process runs, pumping the UI dispatcher
    $dequeuedLine = $null
    while (-not $proc.HasExited) {
        while ($outBuffer.TryDequeue([ref]$dequeuedLine)) {
            ProcessWingetLine $dequeuedLine
        }
        while ($errBuffer.TryDequeue([ref]$dequeuedLine)) {
            ProcessWingetLine $dequeuedLine
        }
        # Pump all pending UI events
        [System.Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke(
            [Action]{}, [Windows.Threading.DispatcherPriority]::Background)
        Start-Sleep -Milliseconds 30
    }

    # Drain remaining output
    Start-Sleep -Milliseconds 200
    while ($outBuffer.TryDequeue([ref]$dequeuedLine)) {
        ProcessWingetLine $dequeuedLine
    }
    while ($errBuffer.TryDequeue([ref]$dequeuedLine)) {
        ProcessWingetLine $dequeuedLine
    }

    Unregister-Event -SourceIdentifier $outId -ErrorAction SilentlyContinue
    Unregister-Event -SourceIdentifier $errId -ErrorAction SilentlyContinue
    Remove-Job -Name $outId -Force -ErrorAction SilentlyContinue
    Remove-Job -Name $errId -Force -ErrorAction SilentlyContinue

    return $proc.ExitCode
}

# Helper: process a single line of winget output
function ProcessWingetLine {
    param([string]$RawLine)
    $trimmed = $RawLine.Trim()
    if ($trimmed -eq '') { return }

    # Capture download URL for display
    if ($trimmed -match 'Downloading\s+(https?://\S+)') {
        $script:downloadUrl = $Matches[1]
        $shortUrl = $script:downloadUrl
        if ($shortUrl.Length -gt 60) {
            $shortUrl = $shortUrl.Substring(0, 57) + "..."
        }
        Write-Log "Downloading: $shortUrl"
        $script:lastWasProgress = $false
        return
    }

    # Detect size/progress lines like "1024 KB / 109 MB" or "52.0 MB / 109 MB"
    if ($trimmed -match '([\d\.]+\s*[KMG]?B)\s*/\s*([\d\.]+\s*[KMG]?B)') {
        $downloaded = $Matches[1]
        $totalSize  = $Matches[2]

        $pct = 0
        try {
            $dlVal = 0; $totVal = 0
            if ($downloaded -match '([\d\.]+)\s*([KMG]?B)') {
                $dlNum  = [double]$Matches[1]
                $dlUnit = $Matches[2]
                $dlVal = switch ($dlUnit) {
                    'KB' { $dlNum * 1024 }
                    'MB' { $dlNum * 1048576 }
                    'GB' { $dlNum * 1073741824 }
                    default { $dlNum }
                }
            }
            if ($totalSize -match '([\d\.]+)\s*([KMG]?B)') {
                $totNum  = [double]$Matches[1]
                $totUnit = $Matches[2]
                $totVal = switch ($totUnit) {
                    'KB' { $totNum * 1024 }
                    'MB' { $totNum * 1048576 }
                    'GB' { $totNum * 1073741824 }
                    default { $totNum }
                }
            }
            if ($totVal -gt 0) {
                $pct = [Math]::Min(100, [Math]::Round($dlVal / $totVal * 100))
            }
        } catch {}

        # Calculate overall progress: each package gets an equal slice
        if ($script:updateTotal -gt 0) {
            $sliceSize = 100.0 / $script:updateTotal
            $baseProgress = ($script:updateCurrent - 1) * $sliceSize
            $overallPct = [Math]::Min(100, [Math]::Round($baseProgress + ($sliceSize * $pct / 100)))
        } else {
            $overallPct = $pct
        }
        Set-ProgressBar -Percent $overallPct

        $progressLine = "  Downloading:  $downloaded / $totalSize  ($pct%)"

        if ($script:lastWasProgress) {
            Write-Log $progressLine -ReplaceLast
        } else {
            Write-Log $progressLine
        }
        $script:lastWasProgress = $true
        return
    }

    # Other percentage patterns
    if ($trimmed -match '(\d+)\s*%') {
        $pct = [int]$Matches[1]
        if ($script:updateTotal -gt 0) {
            $sliceSize = 100.0 / $script:updateTotal
            $baseProgress = ($script:updateCurrent - 1) * $sliceSize
            $overallPct = [Math]::Min(100, [Math]::Round($baseProgress + ($sliceSize * $pct / 100)))
        } else {
            $overallPct = $pct
        }
        Set-ProgressBar -Percent $overallPct
        $script:lastWasProgress = $false
        return
    }

    # Skip raw progress bar lines
    if ($trimmed -match '^[█▓░▒■□\s\|/\-\\]+$') { return }
    if ($trimmed -match '^[\|/\-\\]$') { return }

    # Regular log line
    $script:lastWasProgress = $false
    Write-Log $trimmed
}

# Update Selected
$updateSelectedBtn.Add_Click({
    $toUpdate = @($updatesList.Items | Where-Object { $_.Selected })
    if ($toUpdate.Count -eq 0) { return }

    # Set log mode to update tab
    $script:logMode = 'update'

    $total   = $toUpdate.Count
    $current = 0
    $failed  = [System.Collections.Generic.List[string]]::new()

    # Set script-scoped vars for multi-package progress tracking
    $script:updateTotal   = $total
    $script:updateCurrent = 0

    $updateSelectedBtn.IsEnabled = $false
    $scanUpdatesBtn.IsEnabled    = $false

    # Auto-show log panel
    $logPanel.Visibility = 'Visible'
    $toggleLogBtn.Content = "Hide Log"
    Write-Log "" -Clear

    foreach ($pkg in $toUpdate) {
        $current++
        $script:updateCurrent = $current
        $updateProgressText.Text = "Updating $current / $total : $($pkg.Name)..."
        $updateStatusText.Text   = "Updating $($pkg.Name)..."

        Write-Log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        Write-Log "[$current/$total] Updating: $($pkg.Name)  ($($pkg.Id))"
        Write-Log "  $($pkg.CurrentVersion)  →  $($pkg.NewVersion)"
        Write-Log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

        # Set base progress for this package
        $basePct = [Math]::Round(($current - 1) / $total * 100)
        Set-ProgressBar -Percent $basePct

        try {
            $updateArgs = @("upgrade", "--exact", "--id", $pkg.Id,
                      "--accept-package-agreements", "--accept-source-agreements",
                      "--silent")
            if ($pkg.Source -ne "") {
                $updateArgs += @("--source", $pkg.Source)
            }

            $exitCode = Invoke-WingetWithLog -Arguments $updateArgs

            if ($exitCode -ne 0) {
                Write-Log "  ✗ Failed (exit code: $exitCode)"
                $failed.Add("$($pkg.Name) ($($pkg.Id))")
            } else {
                Write-Log "  ✓ Updated successfully"
            }
        } catch {
            Write-Log "  ✗ Error: $($_.Exception.Message)"
            $failed.Add("$($pkg.Name) ($($pkg.Id))")
        }

        Write-Log ""
    }

    # Complete
    Set-ProgressBar -Percent 100
    Start-Sleep -Milliseconds 300
    Set-ProgressBar -Percent 0
    $script:updateTotal   = 0
    $script:updateCurrent = 0

    $scanUpdatesBtn.IsEnabled = $true

    if ($failed.Count -eq 0) {
        $updateStatusText.Text   = "All $total package(s) updated successfully!"
        $updateProgressText.Text = "Done."
        Write-Log "═══════════════════════════════════════"
        Write-Log "  All $total package(s) updated successfully!"
        Write-Log "═══════════════════════════════════════"
        foreach ($pkg in $toUpdate) {
            $updatesList.Items.Remove($pkg)
        }
    } else {
        $updateStatusText.Text   = "Completed with $($failed.Count) failure(s): $($failed -join ', ')"
        $updateProgressText.Text = "$($total - $failed.Count) succeeded, $($failed.Count) failed."
        Write-Log "═══════════════════════════════════════"
        Write-Log "  $($total - $failed.Count) succeeded, $($failed.Count) failed"
        Write-Log ""
        Write-Log "  Failed packages:"
        foreach ($f in $failed) {
            Write-Log "    ✗ $f"
        }
        Write-Log "═══════════════════════════════════════"
    }

    $anySelected = $false
    foreach ($item in $updatesList.Items) { if ($item.Selected) { $anySelected = $true; break } }
    $updateSelectedBtn.IsEnabled = $anySelected
})

# ── Column Auto-Size (double-click gripper) ──────────────────

function Set-ColumnAutoWidth {
    param($listView, $col)

    $fontSize   = $listView.FontSize
    $fontFamily = $listView.FontFamily
    $culture    = [System.Globalization.CultureInfo]::CurrentUICulture
    $flow       = [System.Windows.FlowDirection]::LeftToRight
    $black      = [System.Windows.Media.Brushes]::Black

    $headerTypeface = New-Object System.Windows.Media.Typeface(
        $fontFamily, [System.Windows.FontStyles]::Normal,
        [System.Windows.FontWeights]::SemiBold, [System.Windows.FontStretches]::Normal)
    $itemTypeface = New-Object System.Windows.Media.Typeface(
        $fontFamily, [System.Windows.FontStyles]::Normal,
        [System.Windows.FontWeights]::Normal, [System.Windows.FontStretches]::Normal)

    $maxWidth = 20.0

    # Measure header label
    if ($null -ne $col.Header -and $col.Header.ToString() -ne '') {
        $ft = New-Object System.Windows.Media.FormattedText(
            $col.Header.ToString(), $culture, $flow, $headerTypeface, 12, $black)
        $maxWidth = [Math]::Max($maxWidth, $ft.Width + 24)
    }

    # Measure each item's value for this column
    $propName = $null
    if ($null -ne $col.DisplayMemberBinding) {
        $propName = $col.DisplayMemberBinding.Path.Path
    }
    if ($null -ne $propName) {
        foreach ($item in $listView.Items) {
            $val = $item.$propName
            if ($null -ne $val -and $val.ToString() -ne '') {
                $ft = New-Object System.Windows.Media.FormattedText(
                    $val.ToString(), $culture, $flow, $itemTypeface, $fontSize, $black)
                $maxWidth = [Math]::Max($maxWidth, $ft.Width + 20)
            }
        }
    }

    $col.Width = [Math]::Ceiling($maxWidth)
}

function Enable-ColumnResize {
    param($listView)
    $listView.Add_PreviewMouseDoubleClick({
        param($s, $e)
        # Walk up from the click source to find the GridViewColumnHeader
        $el = $e.OriginalSource
        $header = $null
        while ($null -ne $el) {
            if ($el -is [System.Windows.Controls.GridViewColumnHeader]) {
                $header = $el; break
            }
            $el = [System.Windows.Media.VisualTreeHelper]::GetParent($el)
        }
        if ($null -ne $header -and $null -ne $header.Column) {
            # Only trigger when double-clicking the gripper zone (rightmost 8 px)
            $pos = $e.GetPosition($header)
            if ($pos.X -ge ($header.ActualWidth - 8)) {
                $e.Handled = $true
                Set-ColumnAutoWidth -listView $s -col $header.Column
            }
        }
    })
}

Enable-ColumnResize $resultsList
Enable-ColumnResize $updatesList
Enable-ColumnResize $customList

# ── Custom Tab ───────────────────────────────────────────────

function Update-CustomBtnState {
    $anySelected = $false
    foreach ($item in $customList.Items) { if ($item.Selected) { $anySelected = $true; break } }
    $customInstallBtn.IsEnabled = $anySelected
    $customRemoveBtn.IsEnabled  = $anySelected
}

# Add package
$customAddBtn.Add_Click({
    $name = $customNameBox.Text.Trim()
    $url  = $customUrlBox.Text.Trim()
    if ($name -eq "" -or $url -eq "") {
        $customStatusText.Text = "Both Name and URL are required."
        return
    }
    if ($url -notmatch '^https?://') {
        $customStatusText.Text = "URL must start with http:// or https://"
        return
    }
    $type       = if ($url -match '\.msi(\?|#|$)') { ".msi" } else { ".exe" }
    $silentArgs = $customArgsBox.Text.Trim()
    $pkg = [PSCustomObject]@{ Selected = $false; Name = $name; Url = $url; Type = $type; Args = $silentArgs }
    $script:customPackages.Add($pkg)
    $customList.Items.Add($pkg) | Out-Null
    $customNameBox.Text = ""
    $customUrlBox.Text  = ""
    $customArgsBox.Text = ""
    $customStatusText.Text = "Added '$name'. $($script:customPackages.Count) package(s) in list."
})

# Enter in URL box triggers Add
$customUrlBox.Add_KeyDown({
    param($s, $e)
    if ($e.Key -eq 'Return') {
        $customAddBtn.RaiseEvent((New-Object System.Windows.RoutedEventArgs(
            [System.Windows.Controls.Primitives.ButtonBase]::ClickEvent)))
    }
})

# Row click toggles checkbox
$customList.Add_PreviewMouseLeftButtonUp({
    param($s, $e)
    $src = $e.OriginalSource
    while ($src -ne $null -and $src -isnot [System.Windows.Controls.CheckBox]) {
        $src = [System.Windows.Media.VisualTreeHelper]::GetParent($src)
    }
    if ($src -isnot [System.Windows.Controls.CheckBox]) {
        $hit = $e.OriginalSource
        while ($hit -ne $null -and $hit -isnot [System.Windows.Controls.ListViewItem]) {
            $hit = [System.Windows.Media.VisualTreeHelper]::GetParent($hit)
        }
        if ($hit -ne $null -and $hit.Content -ne $null) {
            $hit.Content.Selected = -not $hit.Content.Selected
            $customList.Items.Refresh()
        }
    }
    $window.Dispatcher.BeginInvoke([Action]{ Update-CustomBtnState },
        [Windows.Threading.DispatcherPriority]::Input)
})

# Remove selected
$customRemoveBtn.Add_Click({
    $toRemove = @($customList.Items | Where-Object { $_.Selected })
    if ($toRemove.Count -eq 0) { return }
    foreach ($pkg in $toRemove) { $script:customPackages.Remove($pkg) | Out-Null }
    $customList.Items.Clear()
    foreach ($pkg in $script:customPackages) { $customList.Items.Add($pkg) | Out-Null }
    $customInstallBtn.IsEnabled = $false
    $customRemoveBtn.IsEnabled  = $false
    $customStatusText.Text = "Removed $($toRemove.Count) package$(if($toRemove.Count -ne 1){'s'}). $($script:customPackages.Count) remaining."
})

# Toggle log
$customToggleLogBtn.Add_Click({
    if ($customLogPanel.Visibility -eq 'Collapsed') {
        $customLogPanel.Visibility = 'Visible'
        $customToggleLogBtn.Content = "Hide Log"
    } else {
        $customLogPanel.Visibility = 'Collapsed'
        $customToggleLogBtn.Content = "Show Log"
    }
})

# Export list
$customExportBtn.Add_Click({
    if ($script:customPackages.Count -eq 0) {
        $customStatusText.Text = "Nothing to export — list is empty."
        return
    }
    $dlg = New-Object Microsoft.Win32.SaveFileDialog
    $dlg.Filter = "JSON files (*.json)|*.json"
    $dlg.FileName = "custom-install-list"
    if ($dlg.ShowDialog()) {
        $script:customPackages | Select-Object Name, Url, Type, Args |
            ConvertTo-Json -Depth 3 | Set-Content -Path $dlg.FileName -Encoding UTF8
        $customStatusText.Text = "Exported $($script:customPackages.Count) package(s)."
    }
})

# Import list
$customImportBtn.Add_Click({
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Filter = "JSON files (*.json)|*.json|All files (*.*)|*.*"
    if ($dlg.ShowDialog()) {
        try {
            $imported = Get-Content -Path $dlg.FileName -Raw | ConvertFrom-Json
            $count = 0
            foreach ($pkg in $imported) {
                if ($pkg.Name -and $pkg.Url) {
                    $exists = $script:customPackages | Where-Object { $_.Url -eq $pkg.Url }
                    if (-not $exists) {
                        $type = if ($pkg.Type) { $pkg.Type } elseif ($pkg.Url -match '\.msi(\?|#|$)') { ".msi" } else { ".exe" }
                        $script:customPackages.Add([PSCustomObject]@{
                            Selected = $false; Name = $pkg.Name; Url = $pkg.Url; Type = $type
                            Args     = if ($pkg.PSObject.Properties['Args']) { $pkg.Args } else { "" }
                        })
                        $count++
                    }
                }
            }
            $customList.Items.Clear()
            foreach ($pkg in $script:customPackages) { $customList.Items.Add($pkg) | Out-Null }
            $customStatusText.Text = "Imported $count package(s). $($script:customPackages.Count) total."
        } catch {
            $customStatusText.Text = "Failed to import — invalid file format."
        }
    }
})

# Install selected
$customInstallBtn.Add_Click({
    $toInstall = @($customList.Items | Where-Object { $_.Selected })
    if ($toInstall.Count -eq 0) { return }

    $script:logMode = 'custom'
    $total = $toInstall.Count

    $customInstallBtn.IsEnabled = $false
    $customRemoveBtn.IsEnabled  = $false
    $customAddBtn.IsEnabled     = $false
    $customImportBtn.IsEnabled  = $false
    $customExportBtn.IsEnabled  = $false

    $customLogPanel.Visibility = 'Visible'
    $customToggleLogBtn.Content = "Hide Log"
    Write-Log "" -Clear

    $customProgressBarBorder.Visibility = 'Visible'
    Set-ProgressBar -Percent 0

    $msgQueue = [System.Collections.Concurrent.ConcurrentQueue[object]]::new()

    $rs = [RunspaceFactory]::CreateRunspace()
    $rs.ApartmentState = "STA"
    $rs.ThreadOptions  = "ReuseThread"
    $rs.Open()

    $ps = [PowerShell]::Create()
    $ps.Runspace = $rs
    [void]$ps.AddScript({
        param($packages, $queue)
        [Console]::OutputEncoding = [System.Text.Encoding]::UTF8

        $total   = $packages.Count
        $current = 0
        $failed  = [System.Collections.Generic.List[string]]::new()

        foreach ($pkg in $packages) {
            $current++
            $ext      = if ($pkg.Type -eq '.msi') { '.msi' } else { '.exe' }
            $tempFile = [System.IO.Path]::Combine(
                $env:TEMP, "wmi_custom_$([System.Guid]::NewGuid().ToString('N'))$ext")

            $queue.Enqueue([PSCustomObject]@{ T='P'; C=$current; M=$total; N=$pkg.Name })
            $queue.Enqueue([PSCustomObject]@{ T='L'; X="━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" })
            $queue.Enqueue([PSCustomObject]@{ T='L'; X="[$current/$total] $($pkg.Name)" })
            $queue.Enqueue([PSCustomObject]@{ T='L'; X="  URL: $($pkg.Url)" })
            $queue.Enqueue([PSCustomObject]@{ T='L'; X="━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" })

            try {
                $queue.Enqueue([PSCustomObject]@{ T='L'; X="  Downloading..." })
                $wc = New-Object System.Net.WebClient
                $wc.Headers.Add("User-Agent", "Mozilla/5.0 WinGet-MassInstaller")
                $wc.DownloadFile($pkg.Url, $tempFile)
                $queue.Enqueue([PSCustomObject]@{ T='L'; X="  Download complete." })

                $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
                    [Security.Principal.WindowsBuiltInRole]::Administrator)

                # Resolve silent args: use user override, else auto-detect from binary
                $resolvedArgs = $pkg.Args.Trim()
                if ($resolvedArgs -eq '' -and $ext -ne '.msi') {
                    try {
                        $fs  = [System.IO.FileStream]::new($tempFile, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read)
                        $buf = New-Object byte[] ([Math]::Min(65536, $fs.Length))
                        [void]$fs.Read($buf, 0, $buf.Length)
                        $fs.Close()
                        $hdr = [System.Text.Encoding]::ASCII.GetString($buf)
                        if ($hdr -match 'Inno Setup') {
                            $resolvedArgs = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART'
                            $queue.Enqueue([PSCustomObject]@{ T='L'; X="  Detected: Inno Setup" })
                        } elseif ($hdr -match 'NSIS|Nullsoft') {
                            $resolvedArgs = '/S'
                            $queue.Enqueue([PSCustomObject]@{ T='L'; X="  Detected: NSIS" })
                        } else {
                            $resolvedArgs = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART'
                            $queue.Enqueue([PSCustomObject]@{ T='L'; X="  Installer type unknown — using Inno Setup flags" })
                        }
                    } catch {
                        $resolvedArgs = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART'
                    }
                }

                $queue.Enqueue([PSCustomObject]@{ T='L'; X="  Installing silently$(if(-not $isAdmin){' (requesting elevation)' })..." })

                $procArgs = @{ Wait = $true; PassThru = $true }
                if (-not $isAdmin) { $procArgs.Verb = 'RunAs' }

                if ($ext -eq '.msi') {
                    $procArgs.FilePath     = "msiexec.exe"
                    $procArgs.ArgumentList = "/i `"$tempFile`" /quiet /norestart"
                } else {
                    $procArgs.FilePath     = $tempFile
                    $procArgs.ArgumentList = $resolvedArgs
                }
                $proc = Start-Process @procArgs

                $successCodes = @(0, 3010, 1641)   # 3010/1641 = reboot required/initiated
                if ($null -eq $proc -or $proc.ExitCode -in $successCodes) {
                    $rbt = if ($proc -and $proc.ExitCode -in @(3010,1641)) { " (reboot required)" } else { "" }
                    $queue.Enqueue([PSCustomObject]@{ T='L'; X="  ✓ Installed successfully$rbt" })
                } else {
                    $queue.Enqueue([PSCustomObject]@{ T='L'; X="  ✗ Failed (exit code: $($proc.ExitCode))" })
                    $failed.Add($pkg.Name)
                }
            } catch {
                $queue.Enqueue([PSCustomObject]@{ T='L'; X="  ✗ Error: $($_.Exception.Message)" })
                $failed.Add($pkg.Name)
            } finally {
                if (Test-Path $tempFile -ErrorAction SilentlyContinue) {
                    Remove-Item $tempFile -Force -ErrorAction SilentlyContinue
                }
            }
            $queue.Enqueue([PSCustomObject]@{ T='L'; X="" })
        }

        $queue.Enqueue([PSCustomObject]@{ T='D'; M=$total; FC=$failed.Count; FL=$failed })
    }).AddParameter("packages", $toInstall).AddParameter("queue", $msgQueue)

    $handle = $ps.BeginInvoke()

    $ctx = @{
        Ps           = $ps;   Rs         = $rs;   Handle = $handle
        Queue        = $msgQueue;         Total  = $total
        ToInstall    = $toInstall
        InstallBtn   = $customInstallBtn; AddBtn = $customAddBtn
        ImportBtn    = $customImportBtn;  ExportBtn = $customExportBtn
        StatusText   = $customStatusText; ProgressText = $customProgressText
        List         = $customList
    }
    $timer = New-Object System.Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(80)
    $ctx.Timer = $timer

    $timer.Add_Tick({
        $msg = $null
        while ($ctx.Queue.TryDequeue([ref]$msg)) {
            switch ($msg.T) {
                'L' { Write-Log $msg.X }
                'P' {
                    Set-ProgressBar -Percent ([Math]::Round(($msg.C - 1) / $ctx.Total * 100))
                    $ctx.StatusText.Text   = "Installing $($msg.C) / $($ctx.Total): $($msg.N)..."
                    $ctx.ProgressText.Text = "$($msg.C) / $($ctx.Total)"
                }
                'D' {
                    Set-ProgressBar -Percent 100
                    $ok = $msg.M - $msg.FC
                    if ($msg.FC -eq 0) {
                        $ctx.StatusText.Text   = "All $($msg.M) package(s) installed successfully!"
                        $ctx.ProgressText.Text = "Done."
                        Write-Log "═══════════════════════════════════════"
                        Write-Log "  All $($msg.M) package(s) installed successfully!"
                        Write-Log "═══════════════════════════════════════"
                    } else {
                        $ctx.StatusText.Text   = "Completed: $ok succeeded, $($msg.FC) failed."
                        $ctx.ProgressText.Text = "$ok succeeded, $($msg.FC) failed."
                        Write-Log "═══════════════════════════════════════"
                        Write-Log "  $ok succeeded, $($msg.FC) failed"
                        Write-Log "  Failed:"
                        foreach ($f in $msg.FL) { Write-Log "    ✗ $f" }
                        Write-Log "═══════════════════════════════════════"
                    }
                }
            }
        }

        if ($ctx.Handle.IsCompleted -and $ctx.Queue.IsEmpty) {
            $ctx.Timer.Stop()
            try { $ctx.Ps.EndInvoke($ctx.Handle) } catch {}
            $ctx.Ps.Dispose()
            $ctx.Rs.Close()

            Set-ProgressBar -Percent 0

            $ctx.InstallBtn.IsEnabled = $false
            $ctx.AddBtn.IsEnabled     = $true
            $ctx.ImportBtn.IsEnabled  = $true
            $ctx.ExportBtn.IsEnabled  = $true

            foreach ($pkg in $ctx.ToInstall) { $pkg.Selected = $false }
            $ctx.List.Items.Refresh()
            Update-CustomBtnState
        }
    }.GetNewClosure())

    $timer.Start()
})

Update-QueueUI
$window.ShowDialog() | Out-Null
