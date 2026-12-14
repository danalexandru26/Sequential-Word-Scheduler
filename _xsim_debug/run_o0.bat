@echo off
call C:\AMDDesignTools\2025.2.1\Vivado\settings64.bat
cd /d %~dp0
set CORE=%1
set RELAX=%2
if exist xsim.dir rmdir /s /q xsim.dir
call xvlog -sv %CORE% wordSender.sv tb_probe.sv
call xelab --debug typical --relax -O0 tb_wordSender -s snap
call xsim snap -R
